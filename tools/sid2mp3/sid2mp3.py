import json
import os
import queue
import threading
import tkinter as tk
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass
from pathlib import Path
from tkinter import filedialog, messagebox, simpledialog, ttk

from converter import ConversionCancelled, ConversionOptions, Converter
from sid_file import InvalidSidFile, SidFile, read_sid_file
from track_length import SongLengthDatabase, TrackLength, format_time, parse_time

APP_FOLDER = Path(__file__).resolve().parent


@dataclass(frozen=True)
class Job:
    row: str
    sid: SidFile
    songs: tuple
    manual_seconds: float | None


class Settings:
    def __init__(self):
        self.path = APP_FOLDER / "settings.json"
        self.values = {
            "vsid": r"D:\GTK3VICE-3.8-win64\bin\vsid.exe",
            "ffmpeg": r"D:\ffmpeg\bin\ffmpeg.exe",
            "song_lengths": "",
            "output_folder": str(APP_FOLDER / "mp3s"),
            "format": "mp3",
            "bitrate": "192k",
            "chip": "auto",
            "songs": "default",
            "detect_length": True,
            "fallback_length": "3:00",
            "fade": "5",
        }

    def load(self):
        try:
            saved = json.loads(self.path.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            return
        if isinstance(saved, dict):
            self.values.update({key: saved[key] for key in self.values if key in saved})

    def save(self, values):
        self.values = values
        self.path.write_text(json.dumps(values, indent=2), encoding="utf-8")


class ConversionWorker(threading.Thread):
    def __init__(self, jobs, options, song_lengths_path, only_lengths, events):
        super().__init__(daemon=True)
        self.jobs = jobs
        self.options = options
        self.song_lengths_path = song_lengths_path
        self.only_lengths = only_lengths
        self.events = events
        self.cancel_event = threading.Event()
        self.parallel_jobs = max(1, min(8, (os.cpu_count() or 2) // 2))

    def run(self):
        summary = "Finished"
        try:
            song_lengths = None
            if self.song_lengths_path:
                song_lengths = SongLengthDatabase(self.song_lengths_path)
            with ThreadPoolExecutor(self.parallel_jobs) as pool:
                list(pool.map(lambda job: self.process(job, song_lengths), self.jobs))
            if self.cancel_event.is_set():
                summary = "Cancelled"
        except Exception as error:
            summary = f"Stopped: {error}"
        self.events.put(("finished", None, summary))

    def process(self, job, song_lengths):
        if self.cancel_event.is_set():
            return

        def report(status):
            self.events.put(("status", job.row, status))

        converter = Converter(self.options, song_lengths, self.cancel_event, report)
        try:
            for song in job.songs:
                if self.cancel_event.is_set():
                    raise ConversionCancelled()
                self.process_song(converter, job, song)
            report("length found" if self.only_lengths else "done")
        except ConversionCancelled:
            report("cancelled")
        except Exception as error:
            report(f"error: {error}")
        self.events.put(("job_done", job.row, None))

    def process_song(self, converter, job, song):
        if job.manual_seconds is not None:
            length = TrackLength(job.manual_seconds, "manual", False)
        else:
            length = converter.resolve_length(job.sid, song)
        self.events.put(("length", job.row, f"{format_time(length.seconds)} {length.source}"))
        if self.only_lengths:
            return
        suffix = f"_{song:02d}" if len(job.songs) > 1 else ""
        file_name = f"{job.sid.path.stem}{suffix}.{self.options.output_format}"
        converter.convert(job.sid, song, length, self.options.output_folder / file_name)


class Sid2Mp3App:
    def __init__(self, root):
        self.root = root
        self.settings = Settings()
        self.settings.load()
        self.variables = {
            key: tk.BooleanVar(value=value) if isinstance(value, bool) else tk.StringVar(value=value)
            for key, value in self.settings.values.items()
        }
        self.status = tk.StringVar(value="Ready")
        self.sids = {}
        self.manual_lengths = {}
        self.events = queue.Queue()
        self.worker = None
        self.padding = 6
        self.poll_milliseconds = 100

        root.title("SID to MP3")
        root.geometry("1050x680")
        root.minsize(800, 520)
        root.columnconfigure(0, weight=1)
        root.rowconfigure(1, weight=1)
        root.protocol("WM_DELETE_WINDOW", self.close)

        self.build_paths_panel()
        self.build_song_list()
        self.build_options_panel()
        self.build_actions_panel()
        self.add_files(sorted((APP_FOLDER / "sids").glob("*.sid")))

    def build_paths_panel(self):
        panel = ttk.LabelFrame(self.root, text="Tools and folders", padding=self.padding)
        panel.grid(row=0, column=0, sticky="ew", padx=self.padding, pady=self.padding)
        panel.columnconfigure(1, weight=1)
        rows = (
            ("vsid.exe (VICE)", "vsid", self.browse_program),
            ("ffmpeg.exe", "ffmpeg", self.browse_program),
            ("Songlengths.md5 (optional)", "song_lengths", self.browse_song_lengths),
            ("Output folder", "output_folder", self.browse_folder),
        )
        for row, (label, key, browse) in enumerate(rows):
            ttk.Label(panel, text=label).grid(row=row, column=0, sticky="w")
            entry = ttk.Entry(panel, textvariable=self.variables[key])
            entry.grid(row=row, column=1, sticky="ew", padx=self.padding, pady=2)
            button = ttk.Button(panel, text="Browse...", command=lambda k=key, b=browse: b(k))
            button.grid(row=row, column=2)

    def build_song_list(self):
        panel = ttk.Frame(self.root)
        panel.grid(row=1, column=0, sticky="nsew", padx=self.padding)
        panel.columnconfigure(0, weight=1)
        panel.rowconfigure(0, weight=1)
        columns = (
            ("file", "File", 190),
            ("title", "Title", 190),
            ("author", "Author", 170),
            ("songs", "Tunes", 50),
            ("chip", "Chip", 80),
            ("length", "Length", 100),
            ("status", "Status", 220),
        )
        self.song_list = ttk.Treeview(
            panel, columns=[key for key, _, _ in columns], show="headings", selectmode="extended")
        for key, heading, width in columns:
            self.song_list.heading(key, text=heading, anchor="w")
            self.song_list.column(key, width=width, stretch=key in ("title", "status"))
        scrollbar = ttk.Scrollbar(panel, orient="vertical", command=self.song_list.yview)
        self.song_list.configure(yscrollcommand=scrollbar.set)
        self.song_list.grid(row=0, column=0, sticky="nsew")
        scrollbar.grid(row=0, column=1, sticky="ns")
        self.song_list.bind("<Delete>", lambda event: self.remove_selected())
        self.song_list.bind("<Control-a>", lambda event: self.select_all())

    def build_options_panel(self):
        panel = ttk.LabelFrame(self.root, text="Options", padding=self.padding)
        panel.grid(row=2, column=0, sticky="ew", padx=self.padding, pady=self.padding)
        choices = (
            ("Format", "format", ("mp3", "wav")),
            ("Bitrate", "bitrate", ("128k", "192k", "256k", "320k")),
            ("SID chip", "chip", ("auto", "6581", "8580")),
            ("Tunes", "songs", ("default", "all")),
        )
        for label, key, values in choices:
            ttk.Label(panel, text=label).pack(side="left")
            ttk.Combobox(panel, textvariable=self.variables[key], values=values,
                         state="readonly", width=8).pack(side="left", padx=(4, 12))
        ttk.Checkbutton(panel, text="Detect length", variable=self.variables["detect_length"],
                        ).pack(side="left", padx=(0, 12))
        for label, key in (("Otherwise use", "fallback_length"), ("Fade (s)", "fade")):
            ttk.Label(panel, text=label).pack(side="left")
            ttk.Entry(panel, textvariable=self.variables[key], width=6,
                      ).pack(side="left", padx=(4, 12))

    def build_actions_panel(self):
        panel = ttk.Frame(self.root, padding=self.padding)
        panel.grid(row=3, column=0, sticky="ew")
        panel.columnconfigure(6, weight=1)
        actions = (
            ("Add files...", self.browse_sids),
            ("Remove", self.remove_selected),
            ("Set length...", self.set_length),
            ("Find lengths", lambda: self.start(only_lengths=True)),
            ("Convert", lambda: self.start(only_lengths=False)),
        )
        self.idle_buttons = []
        for column, (label, command) in enumerate(actions):
            button = ttk.Button(panel, text=label, command=command)
            button.grid(row=0, column=column, padx=2)
            self.idle_buttons.append(button)
        self.cancel_button = ttk.Button(panel, text="Cancel", command=self.cancel, state="disabled")
        self.cancel_button.grid(row=0, column=5, padx=2)
        self.progress = ttk.Progressbar(panel)
        self.progress.grid(row=0, column=6, sticky="ew", padx=self.padding)
        ttk.Label(panel, textvariable=self.status).grid(
            row=1, column=0, columnspan=7, sticky="w", pady=(4, 0))

    def browse_program(self, key):
        self.store_choice(key, filedialog.askopenfilename(
            initialdir=self.nearest_folder(key),
            filetypes=(("Programs", "*.exe"), ("All files", "*.*"))))

    def browse_song_lengths(self, key):
        self.store_choice(key, filedialog.askopenfilename(
            initialdir=self.nearest_folder(key),
            filetypes=(("HVSC song lengths", "*.md5"), ("All files", "*.*"))))

    def browse_folder(self, key):
        self.store_choice(key, filedialog.askdirectory(initialdir=self.nearest_folder(key)))

    def nearest_folder(self, key):
        current = Path(self.variables[key].get() or APP_FOLDER)
        folder = current if current.is_dir() else current.parent
        return str(folder if folder.is_dir() else APP_FOLDER)

    def store_choice(self, key, chosen):
        if chosen:
            self.variables[key].set(str(Path(chosen)))

    def browse_sids(self):
        self.add_files(filedialog.askopenfilenames(
            initialdir=str(APP_FOLDER / "sids"),
            filetypes=(("SID tunes", "*.sid"), ("All files", "*.*"))))

    def add_files(self, paths):
        listed = {sid.path for sid in self.sids.values()}
        problems = []
        for path in map(Path, paths):
            if path in listed:
                continue
            try:
                sid = read_sid_file(path)
            except (InvalidSidFile, OSError) as error:
                problems.append(str(error))
                continue
            row = self.song_list.insert("", "end", values=(
                path.name, sid.title, sid.author, sid.song_count, sid.chip, "", ""))
            self.sids[row] = sid
        if problems:
            messagebox.showwarning("Some files were skipped", "\n".join(problems))

    def select_all(self):
        self.song_list.selection_set(self.song_list.get_children())
        return "break"

    def remove_selected(self):
        if self.worker:
            return
        for row in self.song_list.selection():
            self.song_list.delete(row)
            del self.sids[row]
            self.manual_lengths.pop(row, None)

    def set_length(self):
        rows = self.song_list.selection()
        if not rows:
            messagebox.showinfo("Set length", "Select one or more tunes first.")
            return
        text = simpledialog.askstring(
            "Set length", "Length as m:ss (empty = automatic)", parent=self.root)
        if text is None:
            return
        try:
            seconds = self.parse_positive_time(text) if text.strip() else None
        except ValueError as error:
            messagebox.showerror("Set length", str(error))
            return
        for row in rows:
            if seconds is None:
                self.manual_lengths.pop(row, None)
                self.song_list.set(row, "length", "")
            else:
                self.manual_lengths[row] = seconds
                self.song_list.set(row, "length", f"{format_time(seconds)} manual")

    def parse_positive_time(self, text):
        seconds = parse_time(text)
        if not 0 < seconds <= 1800:
            raise ValueError("Length must be between 0:01 and 30:00")
        return seconds

    def read_options(self):
        vsid_path = Path(self.variables["vsid"].get())
        ffmpeg_path = Path(self.variables["ffmpeg"].get())
        for label, path in (("vsid.exe", vsid_path), ("ffmpeg.exe", ffmpeg_path)):
            if not path.is_file():
                raise ValueError(f"{label} was not found: {path}")
        song_lengths = self.variables["song_lengths"].get()
        if song_lengths and not Path(song_lengths).is_file():
            raise ValueError(f"Songlengths.md5 was not found: {song_lengths}")
        if not self.variables["output_folder"].get().strip():
            raise ValueError("Choose an output folder")
        return ConversionOptions(
            vsid_path=vsid_path,
            ffmpeg_path=ffmpeg_path,
            output_folder=Path(self.variables["output_folder"].get()),
            output_format=self.variables["format"].get(),
            bitrate=self.variables["bitrate"].get(),
            chip=self.variables["chip"].get(),
            fade_seconds=parse_time(self.variables["fade"].get()),
            fallback_seconds=self.parse_positive_time(self.variables["fallback_length"].get()),
            detect_length=self.variables["detect_length"].get(),
        )

    def create_jobs(self):
        rows = self.song_list.selection() or self.song_list.get_children()
        jobs = []
        for row in rows:
            sid = self.sids[row]
            songs = (sid.start_song,)
            if self.variables["songs"].get() == "all":
                songs = tuple(range(1, sid.song_count + 1))
            jobs.append(Job(row, sid, songs, self.manual_lengths.get(row)))
        return jobs

    def start(self, only_lengths):
        jobs = self.create_jobs()
        if not jobs:
            messagebox.showinfo("SID to MP3", "Add some SID files first.")
            return
        try:
            options = self.read_options()
            self.save_settings()
        except (ValueError, OSError) as error:
            messagebox.showerror("Check the settings", str(error))
            return
        for job in jobs:
            self.song_list.set(job.row, "status", "waiting")
        self.progress.configure(maximum=len(jobs), value=0)
        self.status.set(f"Working on {len(jobs)} file(s)")
        self.worker = ConversionWorker(
            jobs, options, self.variables["song_lengths"].get(), only_lengths, self.events)
        self.set_busy(True)
        self.worker.start()
        self.root.after(self.poll_milliseconds, self.handle_events)

    def handle_events(self):
        while True:
            try:
                kind, row, text = self.events.get_nowait()
            except queue.Empty:
                break
            if kind == "finished":
                self.finish(text)
                return
            if kind == "job_done":
                self.progress.configure(value=self.progress["value"] + 1)
            elif row:
                self.song_list.set(row, kind, text)
        self.root.after(self.poll_milliseconds, self.handle_events)

    def finish(self, summary):
        self.worker = None
        self.set_busy(False)
        failures = 0
        for row in self.song_list.get_children():
            row_status = self.song_list.set(row, "status")
            failures += row_status.startswith("error")
            if row_status == "waiting":
                self.song_list.set(row, "status", "")
        self.status.set(f"{summary}, {failures} error(s)" if failures else summary)

    def set_busy(self, is_busy):
        for button in self.idle_buttons:
            button.configure(state="disabled" if is_busy else "normal")
        self.cancel_button.configure(state="normal" if is_busy else "disabled")

    def cancel(self):
        if self.worker:
            self.worker.cancel_event.set()
            self.status.set("Cancelling...")

    def save_settings(self):
        self.settings.save({key: variable.get() for key, variable in self.variables.items()})

    def close(self):
        if self.worker:
            self.worker.cancel_event.set()
            self.worker.join(timeout=3)
        try:
            self.save_settings()
        except OSError as error:
            messagebox.showwarning("Settings were not saved", str(error))
        self.root.destroy()


if __name__ == "__main__":
    window = tk.Tk()
    Sid2Mp3App(window)
    window.mainloop()
