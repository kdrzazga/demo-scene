class DeadEyes {
    constructor() {
        this.ink = 0x15100c;
    }

    paint(graphics, eyes, eyeColor, radius = 5.2) {
        const reach = radius * 0.7;
        for (const [x, y] of eyes) {
            graphics.fillStyle(eyeColor).fillCircle(x, y, radius);
            graphics.lineStyle(2.4, this.ink).lineBetween(x - reach, y - reach, x + reach, y + reach).lineBetween(x - reach, y + reach, x + reach, y - reach);
        }
    }
}
