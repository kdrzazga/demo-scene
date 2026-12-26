class Voices {
    constructor() {
        this.usualPitch = 190;
        this.pitches = {
            'Zuza': 460,
            'Commandant Heniek': 125,
            'Judge': 105,
            'Andrzej': 340,
            'Maciek': 270,
            'Olaf': 145,
            'Elandor': 235,
            'Strażnik Teksasu': 175,
            'Jerzy': 205,
            'A voice in the dark': 300
        };
    }

    pitchOf(speaker) {
        if (speaker === '') return null;
        return this.pitches[speaker] ?? this.usualPitch;
    }
}
