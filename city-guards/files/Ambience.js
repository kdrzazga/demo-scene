class Ambience {
    constructor(scene, soundBoard) {
        this.scene = scene;
        this.soundBoard = soundBoard;
        this.rootFrequency = 220;
        this.mood = null;
        this.timers = new Map();
        this.tunes = {
            title: { beat: 380, notes: [0, null, 3, 7, 8, null, 7, null, 5, null, 3, 2, 3, null, null, null, -4, null, 0, 3, 5, null, 3, null, 2, null, -1, 2, 0, null, null, null] },
            guardhouse: { beat: 300, notes: [0, null, 0, 3, 5, null, 3, null, 7, null, 5, 3, 0, null, null, null, -2, null, -2, 2, 5, null, 2, null, 3, 2, 0, -2, 0, null, null, null] },
            day: { beat: 620, notes: [7, null, 3, null, 2, null, 0, null, -4, null, 0, null, -5, null, null, null] },
            court: { beat: 560, notes: [0, null, 0, null, 3, 2, 0, null, 0, -1, 0, null, -5, null, null, null] }
        };
        this.basses = {
            fight: { beat: 300, notes: [-24, null, null, -24, null, -21, null, null, -24, null, null, -24, null, -17, -18, null] },
            finalFight: { beat: 220, notes: [-24, null, -24, -23, null, -24, -18, null, -24, null, -24, -23, null, -17, -18, -21] }
        };
        this.moods = {
            title: () => {
                this.repeatRandomly('wind', 2600, 5200);
                this.playTune(this.tunes.title);
            },
            night: () => {
                this.repeatRandomly('cricket', 500, 2200);
                this.repeatRandomly('wind', 3600, 7000);
            },
            day: () => this.playTune(this.tunes.day),
            guardhouse: () => {
                this.repeatRandomly('crackle', 120, 900);
                this.playTune(this.tunes.guardhouse);
            },
            cell: () => {
                this.repeatRandomly('drip', 1200, 3800);
                this.playStrayNotes([-24, -21, -17, -16], 2200, 4600);
            },
            court: () => {
                this.repeatRandomly('bell', 6500, 9000);
                this.playTune(this.tunes.court);
            },
            sewer: () => {
                this.repeatRandomly('drip', 900, 3400);
                this.repeatRandomly('gurgle', 3500, 9000);
                this.playStrayNotes([-12, -9, -5, -4, 0, 3], 1500, 4200);
            },
            danger: () => this.beatDrum(190),
            tension: () => this.beatHeart(),
            fight: () => {
                this.repeatRandomly('drip', 900, 3400);
                this.beatDrum(300);
                this.playTune(this.basses.fight);
            },
            finalFight: () => {
                this.beatDrum(220);
                this.playTune(this.basses.finalFight);
            }
        };
    }

    start(mood) {
        if (mood === this.mood) return;
        this.stop();
        this.mood = mood;
        this.moods[mood]();
    }

    stop() {
        this.timers.forEach(timer => timer.remove());
        this.timers.clear();
        this.mood = null;
    }

    repeatRandomly(effect, shortest, longest) {
        this.repeatAtRandomTimes(effect, shortest, longest, () => this.soundBoard.play(effect));
    }

    playStrayNotes(notes, shortest, longest) {
        this.repeatAtRandomTimes('strayNotes', shortest, longest, () => this.pluck(Phaser.Math.RND.pick(notes)));
    }

    repeatAtRandomTimes(name, shortest, longest, act) {
        this.timers.set(name, this.scene.time.delayedCall(Phaser.Math.Between(shortest, longest), () => {
            act();
            this.repeatAtRandomTimes(name, shortest, longest, act);
        }));
    }

    playInLoop(name, beat, notes, act) {
        let step = 0;
        this.timers.set(name, this.scene.time.addEvent({
            delay: beat, loop: true, callback: () => {
                const note = notes[step % notes.length];
                if (note !== null) act(note);
                step++;
            }
        }));
    }

    beatDrum(beat) {
        this.playInLoop('drum', beat, [1, null, null, 1, null, 1, null, null], () => this.soundBoard.play('drum'));
    }

    beatHeart() {
        this.playInLoop('heart', 230, [1, 1, null, null, null], () => this.soundBoard.play('heartbeat'));
    }

    playTune({ beat, notes }) {
        this.playInLoop('tune', beat, notes, note => this.pluck(note));
    }

    pluck(semitones) {
        this.soundBoard.pluck(this.rootFrequency * 2 ** (semitones / 12));
    }
}
