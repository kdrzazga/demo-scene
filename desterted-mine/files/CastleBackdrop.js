class CastleBackdrop {
    constructor(scene, floorBottom, progress) {
        this.scene = scene;
        this.floorBottom = floorBottom;
        this.graphics = scene.add.graphics();
        this.paintSky();
        this.paintCastle();
        this.paintSmelter(960, 270);
        this.paintGround();
        if (progress < 1) this.paintRubble(700, 420);
        if (progress < 2) this.paintBeams(900, 400);
        this.paintPath();
    }

    paintSky() {
        this.graphics.fillGradientStyle(0x1c2438, 0x1c2438, 0x8a4a34, 0x8a4a34, 1).fillRect(0, 0, 1280, 270);
        this.graphics.fillStyle(0xf0c890).fillCircle(1130, 150, 26);
        this.graphics.fillStyle(0x3a2f3a).fillTriangle(0, 270, 260, 170, 560, 270).fillTriangle(900, 270, 1180, 190, 1400, 270);
    }

    paintCastle() {
        const wall = 0x6a4436;
        const shade = 0x472c24;
        this.graphics.fillStyle(wall).fillRect(180, 130, 90, 150).fillRect(270, 170, 330, 110).fillRect(600, 90, 100, 190);
        this.graphics.fillTriangle(180, 130, 180, 96, 222, 130).fillTriangle(700, 90, 700, 58, 654, 90).fillTriangle(420, 170, 470, 140, 520, 170);
        this.graphics.fillStyle(shade).fillRect(250, 130, 20, 150).fillRect(680, 90, 20, 190).fillRect(270, 262, 330, 18);
        this.graphics.fillStyle(0x15100c);
        for (const x of [300, 360, 480, 540]) this.graphics.fillRoundedRect(x, 196, 24, 38, 10);
        this.graphics.fillRoundedRect(404, 208, 54, 72, 24).fillRect(208, 160, 18, 34).fillRect(638, 126, 20, 38).fillRect(638, 190, 20, 30);
        this.graphics.lineStyle(2, shade);
        for (let y = 150; y < 270; y += 22) this.graphics.lineBetween(186, y, 246, y).lineBetween(606, y, 676, y);
    }

    paintSmelter(x, y) {
        this.graphics.fillStyle(0x54504c).fillRect(x - 110, y - 90, 200, 96).fillRect(x + 40, y - 190, 34, 110);
        this.graphics.fillStyle(0x3a3634).fillTriangle(x - 120, y - 90, x + 30, y - 90, x - 60, y - 134).fillRect(x + 36, y - 196, 42, 10);
        this.graphics.fillStyle(0x0d0906).fillRoundedRect(x - 70, y - 60, 60, 66, 18).fillRect(x + 14, y - 62, 26, 24);
        this.graphics.lineStyle(3, 0xe8b64c, 0.6).lineBetween(x - 60, y + 4, x - 20, y + 4);
    }

    paintGround() {
        this.graphics.fillGradientStyle(0x4a4a2c, 0x4a4a2c, 0x26281a, 0x26281a, 1).fillRect(0, 268, 1280, this.floorBottom - 268);
        const random = new Phaser.Math.RandomDataGenerator(['castle']);
        for (let tuft = 0; tuft < 150; tuft++) {
            const x = random.between(0, 1280);
            const y = random.between(282, this.floorBottom - 6);
            this.graphics.lineStyle(2, random.pick([0x6a6a38, 0x3a4024]), 0.8).lineBetween(x, y, x + random.between(-4, 4), y - random.between(5, 12));
        }
    }

    paintPath() {
        const styles = new TextStyles();
        this.graphics.fillStyle(0x7a6440).fillTriangle(1090, 330, 1180, 330, 1280, this.floorBottom).fillTriangle(1090, 330, 1280, this.floorBottom, 1010, this.floorBottom);
        this.scene.add.text(1130, 306, 'to the Młynówka', styles.make(13, styles.pale, { stroke: '#120c08', strokeThickness: 3 })).setOrigin(0.5);
    }

    paintRubble(x, y) {
        const stones = [[-60, 20, 60], [-10, 28, 70], [45, 18, 58], [-34, -8, 52], [18, -10, 56], [-6, -36, 42]];
        for (const [offsetX, offsetY, size] of stones) {
            this.graphics.fillStyle(0x7a5244).fillEllipse(x + offsetX, y + offsetY, size, size * 0.66);
            this.graphics.fillStyle(0x4f342a).fillEllipse(x + offsetX + 6, y + offsetY + 8, size * 0.6, size * 0.3);
        }
    }

    paintBeams(x, y) {
        this.graphics.lineStyle(14, 0x5a3d22).lineBetween(x - 70, y + 40, x + 60, y - 50).lineBetween(x - 60, y - 36, x + 76, y + 34);
        this.graphics.lineStyle(10, 0x7a5530).lineBetween(x - 84, y + 6, x + 84, y - 6).lineBetween(x - 10, y - 60, x + 6, y + 52);
    }
}
