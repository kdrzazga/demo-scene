class Suspicion {
    constructor(guards, startingLevel) {
        this.lowest = 0;
        this.highest = 10;
        this.moods = [
            { upTo: 2, text: 'trusts you' },
            { upTo: 5, text: 'wonders' },
            { upTo: 8, text: 'watches you' },
            { upTo: this.highest, text: 'is sure' }
        ];
        this.levels = new Map(guards.map(guard => [guard, startingLevel]));
    }

    levelOf(guard) {
        return this.levels.get(guard);
    }

    moodOf(guard) {
        return this.moods.find(mood => this.levelOf(guard) <= mood.upTo).text;
    }

    change(guard, amount) {
        const moodBefore = this.moodOf(guard);
        const level = Math.min(this.highest, Math.max(this.lowest, this.levelOf(guard) + amount));
        this.levels.set(guard, level);
        const mood = this.moodOf(guard);
        return { guard, amount, mood, hasNewMood: mood !== moodBefore };
    }
}
