class CaveBackdrop {
    constructor(scene, width, floorTop, floorBottom, seed, shade = 'brown') {
        this.scene = scene;
        this.width = width;
        this.floorTop = floorTop;
        this.floorBottom = floorBottom;
        this.random = new Phaser.Math.RandomDataGenerator([String(seed)]);
        this.shades = {
            violet: { red: 0.95, green: 0.68, blue: 1.45 },
            red: { red: 1.55, green: 0.62, blue: 0.58 },
            grey: { red: 1.12, green: 1.16, blue: 1.24 }
        };
        this.shade = this.shades[shade] ?? null;
        this.graphics = scene.add.graphics();
        this.paintWall();
        this.paintFloor();
        this.paintStalactites();
        this.paintBeams([180, 640, 1100]);
        this.paintVignette();
        this.addDust();
        this.addTorch(410);
        this.addTorch(870);
    }

    rock(color) {
        if (this.shade === null) return color;
        const { r, g, b } = Phaser.Display.Color.IntegerToRGB(color);
        const brightness = Math.max(r, g, b);
        const channel = share => Math.min(255, Math.round(brightness * share));
        return Phaser.Display.Color.GetColor(channel(this.shade.red), channel(this.shade.green), channel(this.shade.blue));
    }

    paintWall() {
        this.graphics.fillGradientStyle(this.rock(0x0d0906), this.rock(0x0d0906), this.rock(0x2b2017), this.rock(0x2b2017), 1).fillRect(0, 0, this.width, this.floorTop);
        for (let stone = 0; stone < 90; stone++) {
            const x = this.random.between(0, this.width);
            const y = this.random.between(50, this.floorTop - 10);
            this.graphics.fillStyle(this.rock(this.random.pick([0x3a2c20, 0x1d150f, 0x33271c])), 0.55);
            this.graphics.fillEllipse(x, y, this.random.between(30, 90), this.random.between(14, 36));
        }
        for (let vein = 0; vein < 16; vein++) {
            const x = this.random.between(20, this.width - 20);
            const y = this.random.between(70, this.floorTop - 20);
            this.graphics.lineStyle(2, 0xe8b64c, 0.55);
            this.graphics.lineBetween(x, y, x + this.random.between(8, 22), y + this.random.between(-9, 9));
        }
    }

    paintFloor() {
        const height = this.floorBottom - this.floorTop;
        this.graphics.fillGradientStyle(this.rock(0x33271b), this.rock(0x33271b), this.rock(0x1b140d), this.rock(0x1b140d), 1).fillRect(0, this.floorTop, this.width, height);
        for (let pebble = 0; pebble < 120; pebble++) {
            const x = this.random.between(0, this.width);
            const y = this.random.between(this.floorTop + 6, this.floorBottom - 6);
            this.graphics.fillStyle(this.rock(this.random.pick([0x4a3a29, 0x241a12])), 0.7);
            this.graphics.fillEllipse(x, y, this.random.between(4, 18), this.random.between(2, 7));
        }
    }

    paintStalactites() {
        for (let spike = 0; spike < 34; spike++) {
            const x = this.random.between(0, this.width);
            const halfWidth = this.random.between(6, 15);
            const tipY = this.random.between(82, 142);
            this.graphics.fillStyle(this.rock(this.random.pick([0x1a130d, 0x241a12, 0x2e2218])))
                .fillTriangle(x - halfWidth, 60, x + halfWidth, 60, x + this.random.between(-3, 3), tipY);
        }
    }

    paintVignette() {
        this.graphics.fillGradientStyle(0x000000, 0x000000, 0x000000, 0x000000, 0.6, 0, 0.6, 0)
            .fillRect(0, 0, 150, this.floorBottom);
        this.graphics.fillGradientStyle(0x000000, 0x000000, 0x000000, 0x000000, 0, 0.6, 0, 0.6)
            .fillRect(this.width - 150, 0, 150, this.floorBottom);
    }

    addDust() {
        for (let index = 0; index < 22; index++) {
            const mote = this.scene.add.circle(
                this.random.between(0, this.width), this.random.between(120, this.floorBottom - 20), this.random.realInRange(0.8, 1.9), 0xffd9a0, 0.3);
            this.scene.tweens.add({
                targets: mote, x: mote.x + this.random.between(-60, 60), y: mote.y - this.random.between(20, 70), alpha: 0,
                duration: this.random.between(4000, 9000), yoyo: true, repeat: -1, ease: 'Sine.easeInOut'
            });
        }
    }

    paintBeams(positions) {
        this.graphics.fillStyle(0x4a3420).fillRect(0, 52, this.width, 16);
        this.graphics.fillStyle(0x2c1e12).fillRect(0, 64, this.width, 4);
        for (const x of positions) {
            this.graphics.fillStyle(0x4a3420).fillRect(x - 10, 60, 20, this.floorTop - 50);
            this.graphics.fillStyle(0x2c1e12).fillRect(x + 5, 68, 5, this.floorTop - 58);
        }
    }

    addWater() {
        const water = this.scene.add.graphics();
        water.fillStyle(0x2f6a86, 0.45).fillRect(0, this.floorTop + 30, this.width, this.floorBottom - this.floorTop - 30);
        for (let ripple = 0; ripple < 40; ripple++) {
            const x = this.random.between(0, this.width - 60);
            const y = this.random.between(this.floorTop + 40, this.floorBottom - 8);
            water.lineStyle(2, 0xa8d8e8, 0.35).lineBetween(x, y, x + this.random.between(18, 60), y);
        }
    }

    addOldClothes(x, y) {
        const clothes = this.scene.add.graphics();
        clothes.fillStyle(0x16130f).fillEllipse(x, y, 92, 24).fillEllipse(x + 20, y - 8, 48, 18);
        clothes.lineStyle(4, 0xcfc4a6).lineBetween(x - 30, y - 2, x - 6, y + 4).lineBetween(x + 6, y + 6, x + 34, y + 2);
        clothes.fillStyle(0xcfc4a6).fillCircle(x - 40, y - 8, 9);
        clothes.fillStyle(0x16130f).fillCircle(x - 43, y - 9, 2).fillCircle(x - 37, y - 9, 2);
    }

    addFallenOgre(x, y) {
        new TextureFactory(this.scene).addFigure('ogre', x, y, 1.25).setOrigin(0.5).setAngle(90).setTint(0x7a6e62);
    }

    addTunnel(x, y) {
        const tunnel = this.scene.add.graphics();
        tunnel.fillStyle(0x4a3420).fillRect(x - 78, y - 150, 156, 16).fillRect(x - 78, y - 150, 16, 150).fillRect(x + 62, y - 150, 16, 150);
        tunnel.fillStyle(0x050302).fillRect(x - 62, y - 134, 124, 134);
        tunnel.lineStyle(4, 0x6a6258).lineBetween(x - 28, y, x - 78, y + 130).lineBetween(x + 28, y, x + 10, y + 130);
        tunnel.lineStyle(6, 0x4a3420);
        for (let sleeper = 0; sleeper < 5; sleeper++) {
            const sleeperY = y + 12 + sleeper * 26;
            const drift = sleeper * 7;
            tunnel.lineBetween(x - 42 - drift, sleeperY, x + 36 - drift, sleeperY);
        }
    }

    addBoards(x, y) {
        const boards = this.scene.add.graphics();
        boards.lineStyle(14, 0x6a4a2a).lineBetween(x - 72, y - 112, x + 72, y - 78).lineBetween(x - 72, y - 50, x + 72, y - 74);
        boards.fillStyle(0x15100c);
        for (const [nailX, nailY] of [[-64, -110], [64, -80], [-64, -51], [64, -73]]) boards.fillCircle(x + nailX, y + nailY, 3);
    }

    addUnknownCave(x, y) {
        const cave = this.scene.add.graphics();
        cave.fillStyle(0x2b2017).fillEllipse(x, y - 58, 190, 176);
        cave.fillStyle(0x050302).fillEllipse(x, y - 54, 158, 146).fillRect(x - 66, y - 40, 132, 44);
        const glow = this.scene.add.ellipse(x + 8, y - 34, 96, 62, 0xff5a20, 0.16).setBlendMode(Phaser.BlendModes.ADD);
        this.scene.tweens.add({ targets: glow, alpha: 0.35, scaleX: 1.15, duration: 1900, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
    }

    addTreasure(x, y) {
        const treasure = this.scene.add.graphics();
        treasure.fillStyle(0x8a6420).fillEllipse(x, y, 480, 70).fillEllipse(x - 30, y - 24, 330, 70);
        treasure.fillStyle(0xc8922c).fillEllipse(x - 10, y - 8, 430, 52).fillEllipse(x - 40, y - 34, 260, 48);
        for (let coin = 0; coin < 190; coin++) {
            const angle = this.random.realInRange(0, Math.PI * 2);
            const reach = Math.sqrt(this.random.frac());
            treasure.fillStyle(this.random.pick([0xffe08a, 0xe8b64c, 0xb07a24]))
                .fillEllipse(x + Math.cos(angle) * reach * 215, y - 14 + Math.sin(angle) * reach * 34, 10, 6);
        }
    }

    addTorch(x) {
        const y = 118;
        this.graphics.fillStyle(0x5a3d22).fillRect(x - 3, y, 6, 32);
        const glows = [200, 130, 70].map(size =>
            this.scene.add.circle(x, y - 6, size / 2, 0xffa040, 0.09).setBlendMode(Phaser.BlendModes.ADD));
        const flame = this.scene.add.ellipse(x, y - 8, 12, 24, 0xffc860);
        this.scene.tweens.add({
            targets: [...glows, flame], scaleX: 1.12, scaleY: 1.2,
            duration: this.random.between(260, 380), yoyo: true, repeat: -1, ease: 'Sine.easeInOut'
        });
    }
}
