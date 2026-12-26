class GuardhouseBackdrop {
    constructor(scene, stage, bottom) {
        this.scene = scene;
        this.width = 1280;
        this.bottom = bottom;
        this.floorTop = 392;
        this.doorX = 120;
        this.footLine = 462;
        this.pixelsPerMetre = 88;
        this.graphics = scene.add.graphics();
        stage.add(this.graphics);
        this.paintRoom();
        this.paintDoor();
        this.paintWindow(420);
        this.paintBoard(650);
        this.paintWeaponRack(275);
        this.paintBanner(527);
        this.paintBarrel(1222);
        this.paintHeightChart(stage, 850, 1150);
        this.addLantern(stage, 760);
    }

    paintRoom() {
        this.graphics.fillGradientStyle(0x2e2117, 0x2e2117, 0x5a4230, 0x5a4230, 1).fillRect(0, 0, this.width, this.floorTop);
        this.graphics.fillStyle(0x20160f);
        for (let x = 0; x < this.width; x += 64) this.graphics.fillRect(x, 0, 2, this.floorTop);
        this.graphics.fillStyle(0x3a281a).fillRect(0, 30, this.width, 20).fillRect(0, this.floorTop - 12, this.width, 12);
        this.graphics.fillStyle(0x4a3424).fillRect(0, this.floorTop, this.width, this.bottom - this.floorTop);
        this.graphics.fillStyle(0x36251a);
        for (const y of [418, 448, 482]) this.graphics.fillRect(0, y, this.width, 2);
    }

    paintDoor() {
        this.graphics.fillStyle(0x15100c).fillRoundedRect(this.doorX - 58, 186, 116, 210, 24);
        this.graphics.fillGradientStyle(0xb8c4d0, 0xb8c4d0, 0xe0c8a0, 0xe0c8a0, 1).fillRect(this.doorX - 48, 204, 96, 188);
    }

    paintWindow(x) {
        this.graphics.fillStyle(0x15100c).fillRect(x - 46, 130, 92, 82);
        this.graphics.fillStyle(0x9ab0c0).fillRect(x - 40, 136, 80, 70);
        this.graphics.fillStyle(0xffe8b0, 0.07).fillPoints([{ x: x - 40, y: 136 }, { x: x + 40, y: 206 }, { x: x + 210, y: this.floorTop + 60 }, { x: x + 40, y: this.floorTop + 60 }], true);
        this.graphics.fillStyle(0x15100c);
        for (const offset of [-22, 0, 22]) this.graphics.fillRect(x + offset - 3, 130, 6, 82);
    }

    paintWeaponRack(x) {
        for (const offset of [-38, 0, 38]) {
            this.graphics.fillStyle(0x7a5530).fillRect(x + offset - 3, 170, 6, 206);
            this.graphics.fillStyle(0xaab2ba).fillTriangle(x + offset - 6, 172, x + offset + 6, 172, x + offset, 136).fillTriangle(x + offset + 3, 176, x + offset + 24, 170, x + offset + 3, 200);
        }
        this.graphics.fillStyle(0x3a281a).fillRect(x - 62, 240, 124, 10).fillRect(x - 62, 350, 124, 12);
    }

    paintBanner(x) {
        this.graphics.fillStyle(0x33508a).fillRect(x - 24, 92, 48, 92).fillTriangle(x - 24, 184, x + 24, 184, x, 210);
        this.graphics.fillStyle(0xaab2ba).fillCircle(x, 136, 13);
        this.graphics.fillStyle(0x33508a).fillCircle(x, 136, 8);
        this.graphics.fillStyle(0x15100c).fillRect(x - 30, 88, 60, 5);
    }

    paintBarrel(x) {
        this.graphics.fillStyle(0x6a4426).fillEllipse(x, 372, 76, 88).fillEllipse(x, 334, 54, 14);
        this.graphics.fillStyle(0x2c2622).fillRect(x - 37, 350, 74, 5).fillRect(x - 37, 390, 74, 5);
        this.graphics.fillStyle(0x3a281a).fillEllipse(x, 333, 46, 9);
    }

    paintBoard(x) {
        this.graphics.fillStyle(0x6a4a2c).fillRect(x - 62, 120, 124, 92);
        for (const [paperX, paperY] of [[-46, 132], [-8, 128], [24, 138], [-30, 172], [12, 176]]) {
            this.graphics.fillStyle(0xe0d2ac).fillRect(x + paperX, paperY, 28, 32);
            this.graphics.fillStyle(0xa8322c).fillCircle(x + paperX + 14, paperY + 3, 2.5);
        }
    }

    paintHeightChart(stage, left, right) {
        const styles = new TextStyles();
        for (const metres of [1.6, 1.75, 1.9, 2.05]) {
            const y = this.footLine - metres * this.pixelsPerMetre;
            this.graphics.fillStyle(0xe0d2ac, 0.75).fillRect(left, y, right - left, 2);
            stage.add(this.scene.add.text(right + 8, y, metres.toFixed(2), styles.make(13, styles.pale)).setOrigin(0, 0.5));
        }
    }

    addLantern(stage, x) {
        this.graphics.lineStyle(3, 0x15100c).lineBetween(x, 50, x, 84);
        const glow = this.scene.add.circle(x, 98, 110, 0xffb050, 0.1).setBlendMode(Phaser.BlendModes.ADD);
        const flame = this.scene.add.ellipse(x, 98, 13, 24, 0xffd27a);
        stage.add([glow, flame]);
        this.scene.tweens.add({ targets: [glow, flame], scaleX: 1.12, scaleY: 1.16, duration: 380, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
    }
}
