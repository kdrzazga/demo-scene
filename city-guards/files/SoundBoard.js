class SoundBoard {
    constructor(scene) {
        this.context = scene.sound.context;
        this.output = scene.sound.destination;
        this.effects = {
            scream: () => this.playScream(),
            splash: () => this.noise({ from: 1400, to: 300, length: 0.7, volume: 0.3, attack: 0.08 }),
            clank: () => this.playNotes([310, 463], 0.05, { wave: 'square', length: 0.25, volume: 0.07 }),
            step: () => this.noise({ from: 260, to: 120, length: 0.06, volume: 0.22 }),
            cough: () => this.playCough(),
            laugh: () => this.playNotes([740, 620, 740, 620, 520], 0.11, { wave: 'sawtooth', length: 0.1, volume: 0.06 }),
            click: () => this.tone({ wave: 'square', from: 520, to: 380, length: 0.05, volume: 0.05 }),
            page: () => this.noise({ from: 2600, to: 900, length: 0.12, volume: 0.12 }),
            dice: () => this.playDice(),
            swing: () => this.noise({ from: 700, to: 2200, length: 0.14, volume: 0.16 }),
            hit: () => this.playHit(1),
            critical: () => this.playCritical(),
            miss: () => this.noise({ from: 1800, to: 500, length: 0.16, volume: 0.1 }),
            absorb: () => this.tone({ wave: 'sine', from: 1200, to: 300, length: 0.4, volume: 0.16 }),
            arrow: () => this.playArrow(),
            magic: () => this.playNotes([880, 1175, 1568], 0.06, { wave: 'sine', length: 0.3, volume: 0.1 }),
            fire: () => this.playFire(),
            smoke: () => this.noise({ from: 2400, to: 500, length: 0.8, volume: 0.2, attack: 0.05 }),
            explosion: () => this.noise({ from: 900, to: 50, length: 0.9, volume: 0.55 }),
            death: () => this.playDeath(),
            heal: () => this.playNotes([523, 659, 784], 0.09, { wave: 'sine', length: 0.35, volume: 0.13 }),
            poison: () => this.tone({ wave: 'sawtooth', from: 240, to: 110, length: 0.35, volume: 0.08 }),
            gaze: () => this.tone({ wave: 'triangle', from: 180, to: 920, length: 0.5, volume: 0.13 }),
            coin: () => this.playNotes([1568, 2093], 0.07, { wave: 'triangle', length: 0.22, volume: 0.12 }),
            trap: () => this.playTrap(),
            rumble: () => this.noise({ from: 220, to: 60, length: 0.9, volume: 0.5 }),
            curse: () => this.playCurse(),
            repel: () => this.playNotes([1319, 1760, 2637, 3520], 0.05, { wave: 'triangle', length: 0.6, volume: 0.13 }),
            roar: () => this.playRoar(),
            victory: () => this.playNotes([392, 494, 587, 784], 0.13, { wave: 'triangle', length: 0.5, volume: 0.17 }),
            defeat: () => this.playNotes([294, 277, 233, 147], 0.28, { wave: 'triangle', length: 0.8, volume: 0.18 }),
            accusation: () => this.playNotes([294, 311, 440], 0.22, { wave: 'triangle', length: 0.7, volume: 0.15 }),
            retreat: () => this.playNotes([392, 330, 262], 0.12, { wave: 'triangle', length: 0.35, volume: 0.14 }),
            drip: () => this.tone({ wave: 'sine', from: 1500, to: 700, length: 0.09, volume: 0.05 }),
            crackle: () => this.noise({ from: 3000, to: 1600, length: 0.03, volume: 0.07 }),
            wind: () => this.noise({ from: 260, to: 520, length: 2.6, volume: 0.09, attack: 1.2 }),
            cricket: () => this.playNotes([4200, 4200, 4200], 0.06, { wave: 'sine', length: 0.04, volume: 0.018 }),
            gurgle: () => this.playNotes([190, 240, 170, 260], 0.09, { wave: 'sine', length: 0.12, volume: 0.05 }),
            bell: () => this.playBell(),
            heartbeat: () => this.tone({ wave: 'sine', from: 70, to: 38, length: 0.2, volume: 0.26 }),
            bite: () => this.playBite(),
            claw: () => this.noise({ from: 2600, to: 600, length: 0.18, volume: 0.24 }),
            hiss: () => this.noise({ from: 5200, to: 3400, length: 0.3, volume: 0.14, attack: 0.06 }),
            squeak: () => this.playNotes([1900, 2300, 1500], 0.06, { wave: 'triangle', length: 0.09, volume: 0.09 }),
            drum: () => this.tone({ wave: 'sine', from: 95, to: 42, length: 0.28, volume: 0.24 })
        };
    }

    isReady() {
        return Boolean(this.context) && this.context.state === 'running';
    }

    play(name) {
        if (this.isReady()) this.effects[name]();
    }

    speak(pitch) {
        if (!this.isReady()) return;
        const frequency = pitch * (0.92 + Math.random() * 0.2);
        this.tone({ wave: 'triangle', from: frequency, to: frequency * 0.9, length: 0.06, volume: 0.045 });
    }

    pluck(frequency) {
        if (!this.isReady()) return;
        this.tone({ wave: 'triangle', from: frequency, to: frequency, length: 0.7, volume: 0.07 });
        this.tone({ wave: 'sine', from: frequency * 2, to: frequency * 2, length: 0.3, volume: 0.025 });
    }

    createEnvelope({ length, volume, delay = 0, attack = 0.005 }) {
        const start = this.context.currentTime + delay;
        const gain = this.context.createGain();
        gain.gain.setValueAtTime(0.0001, start);
        gain.gain.linearRampToValueAtTime(volume, start + attack);
        gain.gain.exponentialRampToValueAtTime(0.0001, start + length);
        gain.connect(this.output);
        return { gain, start, end: start + length };
    }

    tone(sound) {
        const { gain, start, end } = this.createEnvelope(sound);
        const oscillator = this.context.createOscillator();
        oscillator.type = sound.wave;
        oscillator.frequency.setValueAtTime(sound.from, start);
        oscillator.frequency.exponentialRampToValueAtTime(sound.to, end);
        oscillator.connect(gain);
        oscillator.start(start);
        oscillator.stop(end);
    }

    noise(sound) {
        const { gain, start, end } = this.createEnvelope(sound);
        const sampleCount = Math.ceil(this.context.sampleRate * sound.length);
        const buffer = this.context.createBuffer(1, sampleCount, this.context.sampleRate);
        const samples = buffer.getChannelData(0);
        for (let index = 0; index < sampleCount; index++) samples[index] = Math.random() * 2 - 1;
        const source = this.context.createBufferSource();
        const filter = this.context.createBiquadFilter();
        source.buffer = buffer;
        filter.type = 'bandpass';
        filter.frequency.setValueAtTime(sound.from, start);
        filter.frequency.exponentialRampToValueAtTime(sound.to, end);
        source.connect(filter);
        filter.connect(gain);
        source.start(start);
        source.stop(end);
    }

    playNotes(frequencies, spacing, sound) {
        frequencies.forEach((frequency, index) =>
            this.tone({ ...sound, from: frequency, to: frequency, delay: index * spacing }));
    }

    playDice() {
        for (const delay of [0, 0.07, 0.13, 0.21, 0.27, 0.36]) {
            this.noise({ from: 2400 + Math.random() * 900, to: 1400, length: 0.035, volume: 0.22, delay });
        }
    }

    playHit(strength) {
        this.noise({ from: 900, to: 200, length: 0.13, volume: 0.4 * strength });
        this.tone({ wave: 'sine', from: 170, to: 55, length: 0.17, volume: 0.3 * strength });
    }

    playCritical() {
        this.playHit(1.4);
        this.noise({ from: 3200, to: 700, length: 0.28, volume: 0.25, delay: 0.04 });
    }

    playBite() {
        this.noise({ from: 1700, to: 500, length: 0.06, volume: 0.3 });
        this.noise({ from: 1300, to: 300, length: 0.08, volume: 0.3, delay: 0.08 });
    }

    playBell() {
        for (const [index, overtone] of [1, 2.4, 3.8].entries()) {
            this.tone({ wave: 'sine', from: 196 * overtone, to: 196 * overtone, length: 2.8 / (index + 1), volume: 0.09 / (index + 1) });
        }
    }

    playArrow() {
        this.tone({ wave: 'triangle', from: 420, to: 140, length: 0.09, volume: 0.16 });
        this.noise({ from: 1500, to: 3400, length: 0.2, volume: 0.13, delay: 0.03 });
    }

    playFire() {
        this.noise({ from: 300, to: 1300, length: 0.9, volume: 0.6, attack: 0.15 });
        this.noise({ from: 2200, to: 700, length: 0.7, volume: 0.2, delay: 0.1, attack: 0.1 });
    }

    playCough() {
        for (const delay of [0, 0.22, 0.38]) this.noise({ from: 700, to: 320, length: 0.12, volume: 0.35, delay });
    }

    playScream() {
        this.tone({ wave: 'sawtooth', from: 620, to: 1250, length: 0.5, volume: 0.1, attack: 0.05 });
        this.tone({ wave: 'sawtooth', from: 1250, to: 760, length: 0.9, volume: 0.12, delay: 0.28, attack: 0.1 });
        this.noise({ from: 2600, to: 1500, length: 1, volume: 0.12, delay: 0.1, attack: 0.1 });
    }

    playDeath() {
        this.tone({ wave: 'sawtooth', from: 210, to: 50, length: 0.55, volume: 0.13 });
        this.noise({ from: 380, to: 90, length: 0.3, volume: 0.35, delay: 0.25 });
    }

    playTrap() {
        this.tone({ wave: 'square', from: 1300, to: 900, length: 0.05, volume: 0.09 });
        this.playHit(0.8);
    }

    playCurse() {
        for (const [index, frequency] of [98, 104, 147, 208].entries()) {
            this.tone({ wave: 'sawtooth', from: frequency, to: frequency * 0.7, length: 2, volume: 0.06, delay: index * 0.12, attack: 0.5 });
        }
        this.noise({ from: 500, to: 2400, length: 1.2, volume: 0.2, attack: 0.5 });
    }

    playRoar() {
        for (const frequency of [72, 91, 118]) {
            this.tone({ wave: 'sawtooth', from: frequency * 1.6, to: frequency * 0.6, length: 1.3, volume: 0.12, attack: 0.18 });
        }
        this.noise({ from: 700, to: 160, length: 1.3, volume: 0.5, attack: 0.15 });
    }
}
