class VerminPainter {
    constructor() {
        this.ink = 0x15100c;
        this.fur = 0x6e5a48;
        this.furShade = 0x4e3e32;
        this.skin = 0xd09a8c;
        this.eye = 0xff5a3c;
        this.painters = {
            giantRat: graphics => this.paintGiantRat(graphics),
            ratSwarm: graphics => this.paintRatSwarm(graphics),
            spider: graphics => this.paintSpider(graphics)
        };
    }

    paintGiantRat(graphics) {
        this.paintShadow(graphics, 84);
        graphics.lineStyle(5, this.skin).lineBetween(20, 84, 8, 74).lineBetween(8, 74, 4, 56);
        graphics.fillStyle(this.furShade).fillEllipse(30, 98, 20, 9).fillEllipse(66, 98, 18, 9);
        graphics.fillStyle(this.fur).fillEllipse(42, 78, 56, 40).fillEllipse(70, 72, 32, 28).fillTriangle(72, 60, 72, 84, 100, 78);
        graphics.fillStyle(this.furShade).fillEllipse(34, 72, 30, 18);
        graphics.fillStyle(this.skin).fillCircle(64, 56, 8).fillCircle(99, 77, 3.5);
        graphics.fillStyle(this.eye).fillCircle(80, 69, 3.2);
        graphics.fillStyle(0xf0e6cc).fillTriangle(88, 82, 93, 81, 91, 91);
        graphics.lineStyle(1.5, 0xc8b8a0).lineBetween(92, 77, 106, 70).lineBetween(92, 79, 106, 82);
    }

    paintRatSwarm(graphics) {
        this.paintShadow(graphics, 100);
        const rats = [[24, 72], [50, 64], [74, 72], [14, 86], [40, 82], [66, 86], [28, 98], [56, 98], [82, 96]];
        rats.forEach(([x, y], index) => this.paintSmallRat(graphics, x, y, index % 2 === 0 ? this.fur : this.furShade));
    }

    paintSmallRat(graphics, x, y, color) {
        graphics.lineStyle(2, this.skin).lineBetween(x - 10, y, x - 20, y - 6);
        graphics.fillStyle(this.ink).fillEllipse(x, y + 1, 27, 17);
        graphics.fillStyle(color).fillEllipse(x, y, 24, 14).fillTriangle(x + 7, y - 6, x + 7, y + 6, x + 20, y + 2);
        graphics.fillStyle(this.skin).fillCircle(x + 7, y - 6, 3);
        graphics.fillStyle(this.eye).fillCircle(x + 12, y - 1, 1.7);
    }

    paintSpider(graphics) {
        this.paintShadow(graphics, 84);
        graphics.lineStyle(4, 0x2a2430);
        for (const [hipX, kneeX, footX] of [[42, 24, 8], [46, 34, 24], [56, 68, 78], [60, 80, 96]]) {
            graphics.lineBetween(hipX, 76, kneeX, 52).lineBetween(kneeX, 52, footX, 102);
        }
        graphics.fillStyle(0x3a3044).fillEllipse(38, 72, 42, 36);
        graphics.fillStyle(0xb4d84a).fillTriangle(32, 62, 44, 62, 38, 72).fillTriangle(32, 82, 44, 82, 38, 72);
        graphics.fillStyle(0x4a3e56).fillEllipse(65, 78, 26, 22);
        graphics.fillStyle(this.eye).fillCircle(70, 73, 2.8).fillCircle(76, 76, 2.4).fillCircle(64, 71, 2);
        graphics.fillStyle(0xe8e0cc).fillTriangle(70, 86, 75, 85, 73, 96).fillTriangle(63, 87, 68, 87, 66, 96);
    }

    paintShadow(graphics, width) {
        graphics.fillStyle(0x000000, 0.4).fillEllipse(52, 103, width, 10);
    }
}
