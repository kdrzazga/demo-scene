class SoundBoard {
    constructor(scene) {
        this.context = scene.sound.context;
        this.output = scene.sound.destination;
        this.effects = {
            dice: () => [0, 0.07, 0.13, 0.21, 0.27, 0.36].forEach(delay => this.noise({ from: 2800, to: 1400, length: 0.035, volume: 0.22, delay })),
            'Wawel Dragon': () => this.playFire(),
            'Donkey Monkey': () => this.playBray(),
            'Basilisk': () => this.noise({ from: 5200, to: 3000, length: 0.5, volume: 0.2, attack: 0.06 }),
            'Golden Duck': () => [0, 0.17].forEach(delay => this.tone({ wave: 'sawtooth', from: 430, to: 290, length: 0.13, volume: 0.1, delay })),
            'Bat Cat': () => this.tone({ wave: 'sawtooth', from: 520, to: 980, length: 0.45, volume: 0.08, attack: 0.1 }),
            'Mole Troll': () => this.noise({ from: 260, to: 70, length: 0.7, volume: 0.5, attack: 0.08 }),
            hit: () => this.playHit(),
            trap: () => this.tone({ wave: 'square', from: 1300, to: 900, length: 0.06, volume: 0.1 }),
            blocked: () => this.playNotes([310, 463], 0.05, { wave: 'square', length: 0.25, volume: 0.07 }),
            heal: () => this.playNotes([523, 659, 784], 0.09, { wave: 'sine', length: 0.35, volume: 0.13 }),
            energy: () => this.playNotes([1568, 2093], 0.07, { wave: 'triangle', length: 0.22, volume: 0.1 }),
            move: () => this.playNotes([330, 392], 0.12, { wave: 'triangle', length: 0.16, volume: 0.15 }),
            card: () => this.noise({ from: 2600, to: 900, length: 0.12, volume: 0.15 }),
            victory: () => this.playNotes([392, 494, 587, 784], 0.13, { wave: 'triangle', length: 0.5, volume: 0.17 }),
            defeat: () => this.playNotes([294, 277, 233, 147], 0.28, { wave: 'triangle', length: 0.8, volume: 0.18 })
        };
    }

    play(name) {
        if (this.context?.state === 'running') {
            this.effects[name]();
        }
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
        for (let index = 0; index < sampleCount; index++) {
            samples[index] = Math.random() * 2 - 1;
        }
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
        frequencies.forEach((frequency, index) => this.tone({ ...sound, from: frequency, to: frequency, delay: index * spacing }));
    }

    playHit() {
        this.noise({ from: 900, to: 200, length: 0.13, volume: 0.4 });
        this.tone({ wave: 'sine', from: 170, to: 55, length: 0.17, volume: 0.3 });
    }

    playFire() {
        this.noise({ from: 300, to: 1300, length: 0.8, volume: 0.6, attack: 0.1 });
        this.tone({ wave: 'sawtooth', from: 130, to: 55, length: 0.7, volume: 0.1, attack: 0.1 });
    }

    playBray() {
        this.tone({ wave: 'sawtooth', from: 720, to: 560, length: 0.22, volume: 0.09, attack: 0.03 });
        this.tone({ wave: 'sawtooth', from: 260, to: 190, length: 0.3, volume: 0.12, delay: 0.24, attack: 0.03 });
    }
}
