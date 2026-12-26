class CaseFile {
    constructor() {
        this.suspects = [
            { key: 'andrzej', name: 'Andrzej', metres: 1.75, scaleColor: 'light red', footprint: 'small', isBeaten: false, isFed: false },
            { key: 'maciek', name: 'Maciek', metres: 1.9, scaleColor: 'dark red', footprint: 'large', isBeaten: false, isFed: false }
        ];
        this.shownKeys = [];
        this.executed = null;
        this.released = null;
        this.hasRunOut = false;
        this.hasChased = false;
        this.chaseEnding = null;
    }

    suspect(key) {
        return this.suspects.find(suspect => suspect.key === key);
    }

    isFriendly(suspect) {
        return suspect.isFed && !suspect.isBeaten;
    }

    showToZuza(key) {
        if (!this.shownKeys.includes(key)) this.shownKeys.push(key);
    }

    suspectsNotShown() {
        return this.suspects.filter(suspect => !this.shownKeys.includes(suspect.key));
    }

    condemn(key) {
        this.executed = this.suspect(key);
        this.released = this.suspects.find(suspect => suspect.key !== key);
    }
}
