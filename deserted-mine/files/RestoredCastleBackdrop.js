class RestoredCastleBackdrop extends CastleBackdrop {
    paintSky() {
        this.graphics.fillGradientStyle(0x5a86b8, 0x5a86b8, 0xf0d8a8, 0xf0d8a8, 1).fillRect(0, 0, 1280, 270);
        this.graphics.fillStyle(0xfff0c0).fillCircle(1130, 120, 30);
        this.graphics.fillStyle(0x6a7a5a).fillTriangle(0, 270, 260, 170, 560, 270).fillTriangle(900, 270, 1180, 190, 1400, 270);
    }

    paintCastle() {
        const wall = 0xb06a4c;
        const shade = 0x8a4e38;
        this.graphics.fillStyle(wall).fillRect(180, 120, 90, 160).fillRect(270, 170, 330, 110).fillRect(600, 100, 100, 180);
        this.graphics.fillStyle(shade).fillRect(250, 120, 20, 160).fillRect(680, 100, 20, 180).fillRect(270, 262, 330, 18);
        this.graphics.fillStyle(wall);
        for (let x = 276; x < 590; x += 32) this.graphics.fillRect(x, 156, 18, 16);
        this.graphics.fillStyle(0x9c3a2c).fillTriangle(168, 120, 282, 120, 225, 64).fillTriangle(588, 100, 712, 100, 650, 40);
        this.graphics.fillStyle(0xffe08a);
        for (const x of [300, 360, 480, 540]) this.graphics.fillRoundedRect(x, 196, 24, 38, 10);
        this.graphics.fillRect(208, 150, 18, 34).fillRect(638, 126, 20, 38).fillRect(638, 190, 20, 30);
        this.graphics.fillStyle(0x4a2f1c).fillRoundedRect(404, 208, 54, 72, 24);
        this.paintBanner(225, 64);
        this.paintBanner(650, 40);
    }

    paintBanner(x, top) {
        this.graphics.lineStyle(3, 0x3a2a1c).lineBetween(x, top, x, top - 34);
        this.graphics.fillStyle(0xe8b64c).fillTriangle(x, top - 34, x, top - 14, x + 40, top - 24);
    }

    paintPath() {
        this.graphics.fillStyle(0x9a8458).fillTriangle(410, 280, 452, 280, 560, this.floorBottom).fillTriangle(410, 280, 560, this.floorBottom, 300, this.floorBottom);
    }
}
