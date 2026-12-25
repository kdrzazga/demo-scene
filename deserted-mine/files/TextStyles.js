class TextStyles {
    constructor() {
        this.fontFamily = 'Georgia, serif';
        this.gold = '#e8b64c';
        this.pale = '#d9cbb0';
        this.dim = '#94866d';
        this.red = '#f0705a';
        this.green = '#9ed18a';
        this.white = '#fff8e8';
    }

    make(size, color = this.pale, extra = {}) {
        return { fontFamily: this.fontFamily, fontSize: `${size}px`, color, ...extra };
    }
}
