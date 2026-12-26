class SewerDwellerPainter {
    constructor() {
        this.ink = 0x15100c;
        this.steel = 0xaab2ba;
        this.bone = 0xe8e0cc;
        this.leather = 0x5a3a24;
        this.painters = {
            lizard: graphics => this.paintLizard(graphics, 0x6a8a4a, 0x4a6634),
            giantLizard: graphics => this.paintLizard(graphics, 0x4a7a6a, 0x2f5448),
            centipede: graphics => this.paintCentipede(graphics),
            kobold: graphics => this.paintKobold(graphics, 0x9a6a3c, 0x6e4a2a, false),
            koboldScarred: graphics => this.paintKobold(graphics, 0x86564a, 0x5e3a32, true),
            bandit: graphics => this.paintBandit(graphics, { coat: 0x4a4438, cloth: 0x7a2e2a, hasTwoSwords: false }),
            banditLeader: graphics => this.paintBandit(graphics, { coat: 0x5a1e24, cloth: 0x1e1a20, hasTwoSwords: true }),
            youngTroll: graphics => this.paintTroll(graphics)
        };
    }

    paintShadow(graphics, width) {
        graphics.fillStyle(0x000000, 0.4).fillEllipse(52, 104, width, 10);
    }

    paintLizard(graphics, scales, shade) {
        this.paintShadow(graphics, 88);
        graphics.lineStyle(9, shade).lineBetween(30, 84, 14, 92).lineBetween(14, 92, 2, 84);
        graphics.lineStyle(7, shade).lineBetween(36, 88, 28, 102).lineBetween(62, 88, 70, 102);
        graphics.fillStyle(scales).fillEllipse(48, 82, 48, 24).fillEllipse(77, 72, 28, 18).fillTriangle(80, 64, 80, 80, 101, 76);
        graphics.fillStyle(shade);
        for (const x of [32, 42, 52, 62]) graphics.fillTriangle(x - 5, 73, x + 5, 73, x, 63);
        graphics.fillStyle(0xffd860).fillCircle(80, 68, 3.2);
        graphics.fillStyle(this.ink).fillRect(79.4, 65, 1.5, 6);
        graphics.lineStyle(2, this.ink).lineBetween(82, 77, 99, 77);
        graphics.lineStyle(2, 0xd0503c).lineBetween(100, 77, 108, 74);
    }

    paintCentipede(graphics) {
        this.paintShadow(graphics, 92);
        const segments = [[10, 92], [22, 95], [34, 93], [45, 87], [54, 77], [62, 66], [70, 55]];
        graphics.lineStyle(3, 0xc88a3c);
        for (const [x, y] of segments) graphics.lineBetween(x, y, x - 6, y + 11).lineBetween(x, y, x + 8, y + 10);
        segments.forEach(([x, y], index) =>
            graphics.fillStyle(index % 2 === 0 ? 0x8a3c22 : 0x6a2c1a).fillEllipse(x, y, 18, 15));
        graphics.fillStyle(0xa84a28).fillEllipse(79, 46, 24, 20);
        graphics.fillStyle(0xb4d84a).fillCircle(84, 42, 3);
        graphics.lineStyle(3, this.bone).lineBetween(88, 50, 98, 56).lineBetween(86, 54, 93, 62);
        graphics.lineStyle(2, 0xc88a3c).lineBetween(80, 37, 92, 24).lineBetween(76, 37, 80, 22);
    }

    paintKobold(graphics, scales, shade, hasScar) {
        this.paintShadow(graphics, 56);
        graphics.lineStyle(7, shade).lineBetween(40, 78, 22, 90).lineBetween(22, 90, 10, 80);
        graphics.fillStyle(shade).fillRect(39, 78, 9, 24).fillRect(54, 78, 9, 24).fillEllipse(45, 102, 18, 6).fillEllipse(60, 102, 18, 6);
        graphics.fillStyle(scales).fillEllipse(50, 60, 32, 42);
        graphics.fillStyle(this.leather).fillRoundedRect(35, 60, 31, 24, 4);
        graphics.fillStyle(scales).fillEllipse(50, 30, 27, 25).fillTriangle(56, 21, 56, 41, 82, 34);
        graphics.fillStyle(0xd8c498).fillTriangle(39, 22, 46, 18, 34, 6).fillTriangle(48, 19, 54, 20, 50, 5);
        graphics.fillStyle(0xffd860).fillCircle(57, 27, 3.8);
        graphics.fillStyle(this.ink).fillCircle(58, 27, 1.6);
        graphics.lineStyle(2, this.ink).lineBetween(60, 36, 79, 35);
        if (hasScar) graphics.lineStyle(3, 0xf0c8b0).lineBetween(46, 33, 53, 39);
        graphics.lineStyle(7, scales).lineBetween(60, 54, 78, 56);
        graphics.fillStyle(this.steel).fillTriangle(78, 52, 80, 58, 100, 49);
        graphics.fillStyle(shade).fillCircle(78, 56, 4.5);
    }

    paintBandit(graphics, { coat, cloth, hasTwoSwords }) {
        this.paintShadow(graphics, 58);
        graphics.fillStyle(0x2e2a26).fillRect(38, 78, 10, 24).fillRect(54, 78, 10, 24);
        graphics.fillStyle(this.ink).fillEllipse(44, 102, 18, 7).fillEllipse(60, 102, 18, 7);
        if (hasTwoSwords) this.paintSword(graphics, 28, 68, 14, 40, coat);
        graphics.fillStyle(coat).fillRoundedRect(33, 44, 35, 42, 8);
        graphics.fillStyle(this.leather).fillRect(33, 70, 35, 5);
        graphics.lineStyle(4, this.leather).lineBetween(36, 46, 64, 70);
        graphics.fillStyle(0xd0a07a).fillEllipse(51, 31, 25, 27);
        graphics.fillStyle(cloth).fillRect(39, 34, 25, 9).fillTriangle(40, 42, 63, 42, 54, 52);
        graphics.fillStyle(0x2a201a).fillEllipse(50, 20, 32, 14);
        graphics.fillStyle(this.ink).fillCircle(54, 30, 1.9).fillCircle(61, 30, 1.9);
        if (hasTwoSwords) graphics.fillStyle(0xe8b64c).fillCircle(39, 36, 2.6).fillRect(44, 72, 12, 3);
        this.paintSword(graphics, 80, 60, 100, 32, coat);
    }

    paintSword(graphics, handX, handY, tipX, tipY, sleeve) {
        const shoulderX = handX > 50 ? 63 : 38;
        graphics.lineStyle(8, sleeve).lineBetween(shoulderX, 52, handX, handY);
        graphics.lineStyle(5, this.steel).lineBetween(handX, handY, tipX, tipY);
        graphics.fillStyle(0xd0a07a).fillCircle(handX, handY, 5);
    }

    paintTroll(graphics) {
        const skin = 0x5a7a4a;
        const shade = 0x3e5834;
        this.paintShadow(graphics, 72);
        graphics.fillStyle(shade).fillRect(36, 76, 13, 26).fillRect(54, 76, 13, 26).fillEllipse(42, 102, 22, 8).fillEllipse(62, 102, 22, 8);
        graphics.fillStyle(skin).fillEllipse(50, 60, 46, 48);
        graphics.fillStyle(0x7a9a62).fillEllipse(54, 66, 26, 30);
        graphics.fillStyle(this.leather).fillRoundedRect(33, 76, 36, 13, 4);
        graphics.lineStyle(10, skin).lineBetween(66, 50, 86, 64).lineBetween(34, 50, 20, 74);
        graphics.fillStyle(this.bone).fillTriangle(82, 62, 88, 68, 98, 72).fillTriangle(84, 58, 90, 62, 101, 63)
            .fillTriangle(16, 74, 24, 76, 16, 90).fillTriangle(12, 70, 18, 74, 6, 84);
        graphics.fillStyle(skin).fillEllipse(58, 28, 29, 29).fillTriangle(64, 24, 64, 34, 84, 35);
        graphics.fillStyle(shade).fillTriangle(46, 20, 40, 32, 32, 12);
        graphics.fillStyle(0xffc43a).fillCircle(64, 23, 3);
        graphics.fillStyle(this.ink).fillCircle(65, 23, 1.3).fillRect(57, 37, 16, 3);
        graphics.fillStyle(this.bone).fillTriangle(60, 40, 64, 40, 62, 31).fillTriangle(68, 40, 72, 40, 70, 32);
        graphics.lineStyle(3, 0x2a3a22).lineBetween(50, 14, 44, 4).lineBetween(56, 13, 54, 2).lineBetween(62, 14, 64, 4);
    }
}
