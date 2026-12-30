class StreetBackdrop {
    constructor(scene, stage, bottom, isNight) {
        this.scene = scene;
        this.stage = stage;
        this.width = 1280;
        this.bottom = bottom;
        this.streetTop = 372;
        this.grateX = 560;
        this.grateY = 462;
        this.random = new Phaser.Math.RandomDataGenerator(['street']);
        this.palette = isNight
            ? { skyTop: 0x0a1026, skyBottom: 0x2a2f52, house: 0x1e2234, houseShade: 0x171a29, roof: 0x120f1a, street: 0x2c2f3c, stone: 0x3a3e4e, window: 0xffc860 }
            : { skyTop: 0x5a6a86, skyBottom: 0xd8a878, house: 0x7a6650, houseShade: 0x665443, roof: 0x4a2e28, street: 0x5c564c, stone: 0x736c60, window: 0x2a2420 };
        this.graphics = this.add(scene.add.graphics());
        this.paint(isNight);
    }

    paint(isNight) {
        this.paintSky(isNight);
        this.paintHouses(262, 990);
        this.paintGuardhouse(150);
        this.paintSmithy(1120);
        this.paintCobbles();
        this.lid = this.addGrate();
        this.addSmoke(1213, 122);
        if (isNight) this.addStreetLamp(330);
    }

    add(child) {
        this.stage.add(child);
        return child;
    }

    paintSky(isNight) {
        const { skyTop, skyBottom } = this.palette;
        this.graphics.fillGradientStyle(skyTop, skyTop, skyBottom, skyBottom, 1).fillRect(0, 0, this.width, this.streetTop);
        if (!isNight) return;
        for (let star = 0; star < 70; star++) {
            this.graphics.fillStyle(0xffffff, this.random.realInRange(0.3, 0.9))
                .fillCircle(this.random.between(0, this.width), this.random.between(0, 180), this.random.realInRange(0.6, 1.5));
        }
        this.graphics.fillStyle(0xf4ecc8).fillCircle(860, 78, 32);
        this.graphics.fillStyle(0xd8d0a8).fillCircle(850, 70, 6).fillCircle(870, 88, 8);
    }

    paintHouses(left, right) {
        let x = left;
        while (x < right) {
            const width = this.random.between(98, 136);
            this.paintHouse(x, width, this.random.between(130, 190), this.random.pick([this.palette.house, this.palette.houseShade]));
            x += width - 2;
        }
    }

    paintHouse(x, width, height, color) {
        const top = this.streetTop - height;
        this.graphics.fillStyle(color).fillRect(x, top, width, height);
        this.graphics.fillStyle(this.palette.roof).fillTriangle(x - 8, top, x + width + 8, top, x + width / 2, top - 58);
        for (const [windowX, windowY] of [[0.28, 34], [0.72, 34], [0.28, 88], [0.72, 88]]) {
            this.graphics.fillStyle(this.random.frac() < 0.55 ? this.palette.window : 0x15131a)
                .fillRect(x + width * windowX - 9, top + windowY, 18, 24);
            this.graphics.fillStyle(0x15100c).fillRect(x + width * windowX - 1, top + windowY, 2, 24);
        }
    }

    paintGuardhouse(x) {
        const top = this.streetTop - 210;
        this.graphics.fillStyle(0x565c66).fillRect(x - 120, top, 236, 210);
        for (let tooth = 0; tooth < 6; tooth++) this.graphics.fillRect(x - 120 + tooth * 42, top - 20, 26, 20);
        this.paintDoor(x, 0x4a3222);
        this.graphics.fillStyle(0x33508a).fillTriangle(x - 22, top + 26, x + 22, top + 26, x, top + 80);
        this.graphics.fillStyle(0xe8b64c).fillCircle(x, top + 44, 8);
    }

    paintSmithy(x) {
        const top = this.streetTop - 166;
        this.graphics.fillStyle(0x4a4038).fillRect(x - 120, top, 280, 166);
        this.graphics.fillStyle(this.palette.roof).fillTriangle(x - 134, top, x + 174, top, x + 20, top - 74);
        this.graphics.fillStyle(0x3a302a).fillRect(x + 80, top - 82, 26, 60);
        this.paintDoor(x, 0x6a4426);
        this.graphics.fillStyle(0xff8a3c).fillRect(x + 66, top + 60, 42, 32);
        this.graphics.fillStyle(0x15100c).fillRect(x - 100, top + 40, 46, 9).fillRect(x - 86, top + 49, 18, 12).fillRect(x - 94, top + 61, 34, 7);
    }

    paintDoor(x, color) {
        this.graphics.fillStyle(0x15100c).fillRoundedRect(x - 32, this.streetTop - 112, 64, 114, 14);
        this.graphics.fillStyle(color).fillRoundedRect(x - 27, this.streetTop - 107, 54, 109, 11);
        this.graphics.fillStyle(0xe8b64c).fillCircle(x + 17, this.streetTop - 50, 3.5);
    }

    paintCobbles() {
        this.graphics.fillStyle(this.palette.street).fillRect(0, this.streetTop, this.width, this.bottom - this.streetTop);
        for (let stone = 0; stone < 230; stone++) {
            this.graphics.fillStyle(this.palette.stone, 0.6).fillEllipse(this.random.between(0, this.width),
                this.random.between(this.streetTop + 6, this.bottom - 4), this.random.between(18, 38), this.random.between(7, 13));
        }
    }

    addGrate() {
        this.graphics.fillStyle(0x15181c).fillEllipse(this.grateX, this.grateY, 118, 38);
        this.graphics.fillStyle(0x030504).fillEllipse(this.grateX, this.grateY, 104, 30);
        const lid = this.add(this.scene.add.graphics());
        lid.fillStyle(0x474c52).fillEllipse(this.grateX, this.grateY, 106, 32);
        lid.fillStyle(0x0a0c0b);
        for (let bar = -36; bar <= 36; bar += 14) {
            const halfHeight = 12 * Math.sqrt(1 - (bar / 50) ** 2);
            lid.fillRect(this.grateX + bar - 3, this.grateY - halfHeight, 6, halfHeight * 2);
        }
        return lid;
    }

    addSmoke(x, y) {
        for (let index = 0; index < 5; index++) {
            const puff = this.add(this.scene.add.circle(x, y, 9, 0xb8b0a8, 0.3));
            this.scene.tweens.add({ targets: puff, x: x - 70, y: y - 110, scale: 3, alpha: 0, duration: 4500, delay: index * 900, repeat: -1 });
        }
    }

    addStreetLamp(x) {
        const lampY = this.streetTop - 104;
        this.graphics.fillStyle(0x0e0f14).fillRect(x - 3, lampY, 6, 118).fillRect(x - 10, this.streetTop + 10, 20, 6).fillTriangle(x - 15, lampY - 26, x + 15, lampY - 26, x, lampY - 40);
        this.graphics.fillStyle(0xffc860, 0.12).fillEllipse(x, this.streetTop + 26, 260, 54);
        this.graphics.fillStyle(0xffd890).fillRect(x - 9, lampY - 26, 18, 26);
        const glow = this.add(this.scene.add.circle(x, lampY - 13, 84, 0xffb050, 0.16).setBlendMode(Phaser.BlendModes.ADD));
        this.scene.tweens.add({ targets: glow, scale: 1.1, duration: 520, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
    }

    slideLid(isOpen) {
        this.scene.tweens.add({ targets: this.lid, x: isOpen ? -104 : 0, y: isOpen ? 12 : 0, duration: 260, ease: 'Quad.easeOut' });
    }

    splash() {
        for (let drop = 0; drop < 26; drop++) {
            const water = this.add(this.scene.add.circle(this.grateX + 62, this.grateY - 44, this.random.between(2, 5), 0x7a9a3e));
            this.scene.tweens.add({
                targets: water, x: this.grateX + this.random.between(-34, 34), y: this.grateY + this.random.between(-8, 8),
                delay: drop * 22, duration: 340, ease: 'Quad.easeIn', onComplete: () => water.destroy()
            });
        }
    }
}
