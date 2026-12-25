class Ambience {
    constructor(scene, soundBoard) {
        this.scene = scene;
        this.soundBoard = soundBoard;
        this.rootFrequency = 220;
        this.tunes = {
            tavern: { beat: 260, notes: [0, 3, 7, 12, 10, 7, 3, 5, 0, 3, 8, 12, 10, 8, 7, null, -2, 2, 5, 10, 8, 5, 2, 3, 0, 7, 3, 7, 0, null, null, null] },
            solemn: { beat: 520, notes: [0, null, 7, 8, 7, null, 3, null, 5, null, 2, 3, 0, null, null, null, -4, null, 3, 5, 3, null, 0, null, -5, null, -1, 2, 0, null, null, null] }
        };
        this.moods = {
            cave: () => this.repeatRandomly('drip', 1400, 5200),
            battle: () => this.beatDrum(),
            castle: () => this.repeatRandomly('wind', 2600, 4200),
            tavern: () => {
                this.repeatRandomly('crackle', 90, 700);
                this.playTune(this.tunes.tavern);
            },
            story: () => this.playTune(this.tunes.solemn)
        };
    }

    start(mood) {
        this.moods[mood]();
    }

    repeatRandomly(effect, shortest, longest) {
        this.scene.time.delayedCall(Phaser.Math.Between(shortest, longest), () => {
            this.soundBoard.play(effect);
            this.repeatRandomly(effect, shortest, longest);
        });
    }

    beatDrum() {
        const pattern = [true, false, false, true, false, true, false, false];
        let step = 0;
        this.scene.time.addEvent({
            delay: 300, loop: true, callback: () => {
                if (pattern[step % pattern.length]) this.soundBoard.play('drum');
                step++;
            }
        });
    }

    playTune({ beat, notes }) {
        let step = 0;
        this.scene.time.addEvent({
            delay: beat, loop: true, callback: () => {
                const semitones = notes[step % notes.length];
                if (semitones !== null) this.soundBoard.pluck(this.rootFrequency * 2 ** (semitones / 12));
                step++;
            }
        });
    }
}
