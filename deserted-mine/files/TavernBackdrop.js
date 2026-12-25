class TavernBackdrop {
    constructor(scene, plateCount) {
        this.scene = scene;
        this.floorTop = 250;
        this.floorBottom = 512;
        this.graphics = scene.add.graphics();
        this.paintRoom();
        this.paintNotice(560, 120);
        this.paintBar(20, 300);
        this.paintFire(800, 250);
        this.paintTable(1010, 470);
        this.paintPlates(985, 440, plateCount);
    }

    paintRoom() {
        this.graphics.fillStyle(0x3a2716).fillRect(0, 0, 1280, this.floorTop);
        this.graphics.lineStyle(2, 0x24170c);
        for (let x = 0; x <= 1280; x += 64) this.graphics.lineBetween(x, 52, x, this.floorTop);
        this.graphics.fillStyle(0x24170c).fillRect(0, 44, 1280, 14).fillRect(0, this.floorTop - 6, 1280, 8);
        this.graphics.fillStyle(0x4b3420).fillRect(0, this.floorTop, 1280, this.floorBottom - this.floorTop);
        this.graphics.lineStyle(2, 0x33220f);
        for (let y = this.floorTop + 26; y < this.floorBottom; y += 34) this.graphics.lineBetween(0, y, 1280, y);
        this.graphics.fillStyle(0x10202e).fillRect(1080, 90, 110, 90);
        this.graphics.fillStyle(0xd8d4b0).fillCircle(1160, 116, 12);
        this.graphics.lineStyle(6, 0x24170c).strokeRect(1080, 90, 110, 90).lineBetween(1135, 90, 1135, 180);
    }

    paintNotice(x, y) {
        const styles = new TextStyles();
        this.graphics.fillStyle(0xd9c79a).fillRect(x - 70, y - 48, 140, 96);
        this.graphics.fillStyle(0x7a2f22).fillCircle(x, y - 42, 4);
        this.scene.add.text(x, y + 2, 'BRAVE PEOPLE\nWANTED\nask for Durgin', styles.make(14, '#3a2716', { align: 'center' })).setOrigin(0.5);
    }

    paintBar(x, y) {
        for (const [index, barrelX] of [x + 40, x + 120, x + 200].entries()) {
            this.graphics.fillStyle(index % 2 === 0 ? 0x6a4a2a : 0x7a5530).fillEllipse(barrelX, y - 100, 66, 70);
            this.graphics.lineStyle(3, 0x24170c).strokeEllipse(barrelX, y - 100, 66, 70).strokeEllipse(barrelX, y - 100, 44, 48);
        }
    }

    paintCounter(x, y) {
        const counter = this.scene.add.graphics();
        counter.fillStyle(0x5a3d22).fillRect(x, y, 300, 54);
        counter.fillStyle(0x7a5530).fillRect(x - 8, y - 8, 316, 12);
    }

    paintFire(x, y) {
        this.graphics.fillStyle(0x5a5248).fillRect(x - 80, y - 150, 160, 150);
        this.graphics.fillStyle(0x0d0906).fillRect(x - 52, y - 92, 104, 92);
        const flames = [[-20, 50, 0xff7a2a], [18, 44, 0xff7a2a], [0, 66, 0xffc860]].map(([offset, height, color]) =>
            this.scene.add.ellipse(x + offset, y - 4, 32, height, color, 0.9).setOrigin(0.5, 1));
        const glow = this.scene.add.circle(x, y - 30, 130, 0xffa040, 0.09).setBlendMode(Phaser.BlendModes.ADD);
        this.scene.tweens.add({
            targets: [...flames, glow], scaleY: 1.18, duration: 320, yoyo: true, repeat: -1, ease: 'Sine.easeInOut'
        });
    }

    paintTable(x, y) {
        this.tableX = x;
        this.tableY = y;
        this.graphics.fillStyle(0x33220f).fillRect(x - 66, y - 10, 10, 34).fillRect(x + 56, y - 10, 10, 34);
        this.graphics.fillStyle(0x7a5530).fillEllipse(x, y - 14, 170, 34);
    }

    paintPlates(x, y, count) {
        const plates = this.scene.add.graphics().setDepth(480);
        const perPile = 10;
        for (let plate = 0; plate < count; plate++) {
            const pile = Math.floor(plate / perPile);
            const plateY = y + 12 - (plate % perPile) * 6;
            plates.fillStyle(0xe8e0cc).fillEllipse(x + pile * 34 - 34, plateY, 32, 9);
            plates.lineStyle(1, 0x8a7f6a).strokeEllipse(x + pile * 34 - 34, plateY, 32, 9);
        }
    }
}
