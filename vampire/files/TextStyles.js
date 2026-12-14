class TextStyles {
    constructor() {
        this.fontFamily = 'Georgia, serif';
        this.gold = '#e2bf74';
        this.pale = '#d9cfc2';
        this.red = '#ff5a52';
        this.green = '#8fe08a';
    }

    make(size, color) {
        return { fontFamily: this.fontFamily, fontSize: `${size}px`, color: color || this.pale };
    }
}
