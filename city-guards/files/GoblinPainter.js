class GoblinPainter {
    constructor() {
        this.skin = 0x9a9a3e;
        this.skinShade = 0x74762c;
        this.steel = 0xaab2ba;
        this.bone = 0xe0d6bc;
        this.magic = 0x7dff6a;
        this.ink = 0x15100c;
        this.painters = {
            goblin: graphics => this.paintGoblin(graphics),
            shaman: graphics => this.paintShaman(graphics)
        };
    }

    paintGoblin(graphics) {
        this.paintShadow(graphics);
        this.paintLegs(graphics);
        graphics.fillStyle(this.skin).fillEllipse(50, 62, 30, 36);
        graphics.fillStyle(0x6a4630).fillRoundedRect(35, 70, 30, 14, 4);
        graphics.fillStyle(0x9a7a54).fillTriangle(36, 80, 46, 80, 41, 90).fillTriangle(54, 80, 64, 80, 59, 90);
        this.paintHead(graphics);
        graphics.fillStyle(0xa8322c).fillEllipse(50, 23, 30, 13).fillTriangle(36, 23, 28, 32, 40, 28);
        this.paintArm(graphics, 62, 56, 80, 58);
        this.paintArm(graphics, 38, 56, 22, 66);
        this.paintDagger(graphics, 80, 58, 101, 46);
        this.paintDagger(graphics, 22, 66, 8, 82);
    }

    paintShaman(graphics) {
        this.paintShadow(graphics);
        graphics.fillStyle(0x4a3a4e).fillTriangle(50, 40, 26, 102, 76, 102).fillEllipse(50, 58, 32, 34);
        graphics.fillStyle(0x33283a).fillTriangle(30, 102, 40, 102, 35, 90).fillTriangle(52, 102, 62, 102, 57, 88);
        this.paintHead(graphics);
        graphics.fillStyle(this.bone).fillEllipse(49, 22, 30, 18).fillTriangle(38, 18, 44, 14, 32, 2).fillTriangle(56, 14, 62, 18, 66, 2);
        graphics.fillStyle(this.ink).fillCircle(45, 22, 3.5).fillCircle(56, 22, 3.5);
        for (const [x, y] of [[40, 50], [46, 54], [53, 54], [59, 50]]) graphics.fillStyle(this.bone).fillCircle(x, y, 3);
        graphics.lineStyle(5, 0x5c4028).lineBetween(82, 24, 82, 102);
        this.paintArm(graphics, 62, 58, 82, 60);
        graphics.fillStyle(this.magic, 0.35).fillCircle(82, 20, 13);
        graphics.fillStyle(this.magic).fillCircle(82, 20, 7);
        graphics.fillStyle(0xeaffe4).fillCircle(84, 18, 2.5);
    }

    paintShadow(graphics) {
        graphics.fillStyle(0x000000, 0.4).fillEllipse(50, 104, 56, 10);
    }

    paintLegs(graphics) {
        graphics.fillStyle(this.skinShade).fillRect(39, 82, 8, 20).fillRect(54, 82, 8, 20);
        graphics.fillEllipse(45, 102, 17, 6).fillEllipse(60, 102, 17, 6);
    }

    paintHead(graphics) {
        graphics.fillStyle(this.skin).fillTriangle(40, 28, 40, 40, 14, 26).fillTriangle(60, 28, 60, 40, 86, 26).fillEllipse(50, 34, 27, 27);
        graphics.fillStyle(this.skinShade).fillTriangle(56, 32, 56, 40, 67, 39);
        graphics.fillStyle(0xffc43a).fillCircle(48, 32, 3.4).fillCircle(58, 31, 3.4);
        graphics.fillStyle(this.ink).fillCircle(49, 32, 1.4).fillCircle(59, 31, 1.4).fillRect(47, 42, 13, 2.5);
        graphics.fillStyle(this.bone).fillTriangle(48, 44, 51, 44, 49.5, 39).fillTriangle(55, 44, 58, 44, 56.5, 39);
    }

    paintArm(graphics, fromX, fromY, toX, toY) {
        graphics.lineStyle(7, this.skin).lineBetween(fromX, fromY, toX, toY);
        graphics.fillStyle(this.skinShade).fillCircle(toX, toY, 4.5);
    }

    paintDagger(graphics, handX, handY, tipX, tipY) {
        graphics.lineStyle(5, this.steel).lineBetween(handX, handY, tipX, tipY);
        graphics.fillStyle(0x6a4630).fillCircle(handX, handY, 3);
    }
}
