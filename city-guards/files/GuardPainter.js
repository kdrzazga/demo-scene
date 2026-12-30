class GuardPainter {
    constructor() {
        this.steel = 0xaab2ba;
        this.wood = 0x7a5530;
        this.brass = 0xe8b64c;
        this.ink = 0x15100c;
        this.uniform = 0x33508a;
        this.uniformShade = 0x243a66;
        this.deadEyes = new DeadEyes();
        const looks = {
            olaf: { skin: 0xe0b088, sleeves: 0x8d959e, legs: 0x5a6068, headgear: 'ironCap', beard: 0xb9793a, weapon: 'longsword', shield: 0x33508a },
            elandor: { skin: 0xf0d2b0, sleeves: 0x8d959e, legs: 0x4a4e58, headgear: 'longHair', hair: 0xe9d9a0, hasPointedEars: true, weapon: 'twoBlades' },
            teksasu: { skin: 0xc99468, sleeves: 0xc2c8ce, legs: 0x8d939c, headgear: 'rangerHat', beard: 0x8a5028, hasPointedEars: true, weapon: 'crossbow', shield: 0xb8bec6 },
            jerzy: { skin: 0xdba880, sleeves: 0x5a4030, legs: 0x3a2c22, headgear: 'hood', weapon: 'bow' }
        };
        this.headgearPainters = {
            ironCap: graphics => this.paintIronCap(graphics),
            longHair: (graphics, look) => this.paintLongHair(graphics, look),
            rangerHat: graphics => this.paintRangerHat(graphics),
            hood: graphics => this.paintHood(graphics)
        };
        this.weaponPainters = {
            longsword: graphics => this.paintBlade(graphics, 78, 6),
            twoBlades: graphics => this.paintTwoBlades(graphics),
            crossbow: graphics => this.paintCrossbow(graphics),
            bow: graphics => this.paintBow(graphics)
        };
        this.buttonHeights = [51, 58, 65, 81];
        this.lostButtonHeight = 58;
        this.lostButtonPainters = {
            Unbuttoned: graphics => this.paintLooseThread(graphics),
            Resewn: graphics => graphics.fillStyle(0xb8c4d0).fillCircle(53, this.lostButtonHeight, 2.4)
        };
        const buttonStates = [['', null], ...Object.entries(this.lostButtonPainters)];
        this.painters = Object.fromEntries(Object.entries(looks).flatMap(([key, look]) =>
            buttonStates.flatMap(([state, paintLostButton]) => [
                [`${key}${state}`, graphics => this.paintGuard(graphics, { ...look, paintLostButton })],
                [`${key}${state}Dead`, graphics => this.paintDeadGuard(graphics, { ...look, paintLostButton })]
            ])));
    }

    paintGuard(graphics, look) {
        graphics.fillStyle(0x000000, 0.4).fillEllipse(50, 104, 56, 10);
        this.paintLegs(graphics, look);
        this.paintUniform(graphics, look);
        this.paintHead(graphics, look);
        if (look.beard) this.paintBeard(graphics, look);
        this.headgearPainters[look.headgear](graphics, look);
        this.weaponPainters[look.weapon](graphics);
        this.paintArm(graphics, look);
        if (look.shield) this.paintShield(graphics, look);
    }

    paintDeadGuard(graphics, look) {
        this.paintLegs(graphics, look);
        this.paintUniform(graphics, look);
        this.paintHead(graphics, look);
        if (look.beard) this.paintBeard(graphics, look);
        this.headgearPainters[look.headgear](graphics, look);
        this.deadEyes.paint(graphics, [[49.5, 32], [59.5, 32]], 0xffffff, 4.6);
        this.paintArm(graphics, look);
    }

    paintLegs(graphics, look) {
        graphics.fillStyle(look.legs).fillRect(38, 78, 10, 24).fillRect(53, 78, 10, 24);
        graphics.fillStyle(this.ink).fillRoundedRect(36, 96, 15, 8, 2).fillRoundedRect(51, 96, 15, 8, 2);
    }

    paintUniform(graphics, look) {
        graphics.fillStyle(look.sleeves).fillEllipse(35, 51, 15, 16).fillEllipse(65, 51, 15, 16);
        graphics.fillStyle(this.uniform).fillRoundedRect(35, 44, 30, 44, 5);
        graphics.fillStyle(this.uniformShade).fillRect(36, 47, 7, 39);
        graphics.fillStyle(0x4a3222).fillRect(35, 70, 30, 5);
        graphics.fillStyle(this.brass).fillRect(48, 69, 7, 7);
        this.buttonHeights.filter(y => !look.paintLostButton || y !== this.lostButtonHeight).forEach(y => graphics.fillCircle(53, y, 2));
        if (look.paintLostButton) look.paintLostButton(graphics);
    }

    paintHead(graphics, look) {
        graphics.fillStyle(look.skin);
        if (look.hasPointedEars) graphics.fillTriangle(41, 28, 41, 36, 26, 22);
        graphics.fillEllipse(50, 32, 24, 27);
        graphics.fillStyle(0xffffff).fillEllipse(52, 31, 5, 4).fillEllipse(59, 31, 5, 4);
        graphics.fillStyle(this.ink).fillCircle(52.6, 31, 1.6).fillCircle(59.6, 31, 1.6);
        graphics.lineStyle(1.5, look.beard ?? look.hair ?? 0x3a2418).lineBetween(49, 27.5, 54, 28).lineBetween(57, 28, 62, 27);
        graphics.lineStyle(1.5, 0x7a3a2c).lineBetween(53, 39, 59, 38.5);
    }

    paintLooseThread(graphics) {
        graphics.fillStyle(this.ink).fillCircle(53, this.lostButtonHeight, 1.4);
        graphics.lineStyle(1, 0xe8e0cc).lineBetween(53, this.lostButtonHeight, 57, this.lostButtonHeight + 4);
    }

    paintBeard(graphics, look) {
        graphics.fillStyle(look.beard).fillEllipse(53, 41, 22, 13);
        graphics.fillStyle(0x4a2018).fillRect(52, 39, 8, 2);
    }

    paintIronCap(graphics) {
        graphics.fillStyle(this.steel).fillEllipse(50, 22, 30, 20).fillRect(35, 21, 32, 5);
        graphics.fillStyle(0x7d858d).fillRect(35, 24, 32, 2).fillRect(57, 24, 4, 9);
    }

    paintLongHair(graphics, look) {
        graphics.fillStyle(look.hair).fillEllipse(48, 20, 27, 14).fillRoundedRect(34, 20, 9, 38, 4);
    }

    paintRangerHat(graphics) {
        graphics.fillStyle(0x8a6a44).fillEllipse(51, 21, 52, 9).fillRoundedRect(38, 5, 26, 16, 6);
        graphics.fillStyle(0x4a3222).fillRect(38, 16, 26, 4);
        this.paintStar(graphics, 51, 12, 5);
    }

    paintStar(graphics, x, y, radius) {
        graphics.fillStyle(this.brass);
        for (let point = 0; point < 5; point++) {
            const angle = point * Math.PI * 0.4 - Math.PI / 2;
            const corner = (turn, reach) => [x + Math.cos(angle + turn) * reach, y + Math.sin(angle + turn) * reach];
            graphics.fillTriangle(...corner(0, radius), ...corner(2.2, radius * 0.5), ...corner(-2.2, radius * 0.5));
        }
    }

    paintHood(graphics) {
        graphics.fillStyle(this.uniformShade).fillEllipse(47, 23, 34, 24).fillRoundedRect(31, 22, 12, 28, 5);
        graphics.fillStyle(0x4a3020).fillTriangle(44, 27, 60, 24, 48, 33);
    }

    paintArm(graphics, look) {
        graphics.fillStyle(look.sleeves).fillRoundedRect(62, 52, 15, 8, 3);
        graphics.fillStyle(look.skin).fillCircle(78, 56, 5);
    }

    paintShield(graphics, look) {
        graphics.fillStyle(look.shield).fillRoundedRect(17, 52, 25, 20, 4).fillTriangle(17, 69, 42, 69, 29, 89);
        this.paintStar(graphics, 29, 65, 9);
    }

    paintBlade(graphics, x, top) {
        graphics.fillStyle(this.steel).fillRect(x - 2.5, top + 8, 5, 42 - top).fillTriangle(x - 2.5, top + 8, x + 2.5, top + 8, x, top);
        graphics.fillStyle(this.brass).fillRect(x - 8, 49, 16, 4);
        graphics.fillStyle(this.wood).fillRect(x - 2, 53, 4, 10);
    }

    paintTwoBlades(graphics) {
        this.paintBlade(graphics, 78, 14);
        graphics.fillStyle(0x8d959e).fillRoundedRect(20, 54, 17, 8, 3);
        graphics.lineStyle(5, this.steel).lineBetween(20, 56, 10, 38).lineBetween(10, 38, 14, 20);
        graphics.fillStyle(this.brass).fillRect(13, 54, 14, 4);
    }

    paintCrossbow(graphics) {
        graphics.fillStyle(this.wood).fillRect(66, 53, 32, 5);
        graphics.lineStyle(4, this.steel).lineBetween(90, 40, 95, 55).lineBetween(95, 55, 90, 71);
        graphics.lineStyle(1, 0xe8e0cc).lineBetween(90, 40, 78, 55).lineBetween(78, 55, 90, 71);
    }

    paintBow(graphics) {
        graphics.lineStyle(4, this.wood).beginPath().arc(66, 55, 30, -1.1, 1.1).strokePath();
        graphics.lineStyle(1, 0xe8e0cc).lineBetween(80, 28, 80, 82);
    }
}
