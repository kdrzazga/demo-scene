class TownPainter {
    constructor() {
        this.ink = 0x15100c;
        this.brass = 0xe8b64c;
        this.steel = 0xaab2ba;
        this.deadEyes = new DeadEyes();
        this.andrzej = { scales: 0xc4583c, shade: 0x94402c, belly: 0xe0a070, scarLength: 13, cloth: 0x6a6a34 };
        this.maciek = { scales: 0x7e2a22, shade: 0x561c18, belly: 0xa8643e, scarLength: 8, cloth: 0x4a5a6a };
        this.hooded = { scales: 0xa04030, shade: 0x742c22, belly: 0xc4805a, cloth: 0x3a3428 };
        const maidenPoses = {
            zuza: { arm: 'down' },
            zuzaBucket: { arm: 'down', hasBucket: true },
            zuzaScared: { arm: 'up', isScreaming: true },
            zuzaBandaged: { arm: 'down', hasBandage: true },
            zuzaPointing: { arm: 'pointing', hasBandage: true },
            zuzaDead: { arm: 'down', hasBandage: true, isDead: true }
        };
        this.painters = {
            ...Object.fromEntries(Object.entries(maidenPoses).map(([key, pose]) => [key, graphics => this.paintZuza(graphics, pose)])),
            heniek: graphics => this.paintHeniek(graphics),
            judge: graphics => this.paintJudge(graphics),
            townsman: graphics => this.paintTownsman(graphics, false),
            mourner: graphics => this.paintTownsman(graphics, true),
            andrzej: graphics => this.paintKobold(graphics, this.andrzej, false),
            andrzejArmed: graphics => this.paintKobold(graphics, this.andrzej, true),
            maciek: graphics => this.paintKobold(graphics, this.maciek, false),
            maciekArmed: graphics => this.paintKobold(graphics, this.maciek, true),
            andrzejDead: graphics => this.paintKobold(graphics, this.andrzej, false, true),
            maciekDead: graphics => this.paintKobold(graphics, this.maciek, false, true),
            hoodedKobold: graphics => this.paintHoodedKobold(graphics)
        };
    }

    paintShadow(graphics) {
        graphics.fillStyle(0x000000, 0.4).fillEllipse(50, 104, 56, 10);
    }

    paintZuza(graphics, pose) {
        const skin = 0xf0c4a0;
        const hair = 0xd9a04a;
        if (!pose.isDead) this.paintShadow(graphics);
        graphics.lineStyle(7, hair).lineBetween(38, 30, 32, 54).lineBetween(32, 54, 34, 66);
        graphics.fillStyle(0xb23a3a).fillCircle(34, 68, 4);
        graphics.fillStyle(0x9a3440).fillTriangle(50, 48, 27, 100, 73, 100);
        graphics.fillStyle(0x7a2834).fillTriangle(42, 66, 27, 100, 40, 100);
        graphics.fillStyle(0xe8dcc4).fillRoundedRect(38, 44, 25, 26, 6).fillTriangle(52, 66, 42, 95, 64, 95);
        graphics.fillStyle(0x5a3424).fillRect(37, 66, 27, 5);
        graphics.fillStyle(this.ink).fillEllipse(44, 102, 14, 6).fillEllipse(58, 102, 14, 6);
        graphics.fillStyle(skin).fillEllipse(50, 32, 25, 27);
        graphics.fillStyle(hair).fillEllipse(48, 21, 29, 15).fillEllipse(39, 28, 8, 14);
        if (pose.isDead) this.deadEyes.paint(graphics, [[47, 31], [59, 31]], 0xffffff);
        else this.paintCrossedEyes(graphics);
        graphics.fillStyle(0xe08a7a, 0.6).fillCircle(43, 38, 3).fillCircle(61, 37, 3);
        if (pose.isScreaming) graphics.fillStyle(0x5a1a1a).fillEllipse(54, 41, 7, 8);
        else graphics.fillStyle(0xa8443c).fillRect(50, 41, 7, 2);
        this.paintZuzaArm(graphics, skin, pose);
    }

    paintCrossedEyes(graphics) {
        graphics.fillStyle(0xffffff).fillEllipse(48, 32, 8, 9).fillEllipse(58, 32, 8, 9);
        graphics.fillStyle(0x2a5a8a).fillCircle(50.5, 33, 2.1).fillCircle(55.5, 31, 2.1);
        graphics.fillStyle(this.ink).fillCircle(50.8, 33, 1).fillCircle(55.2, 31, 1);
    }

    paintZuzaArm(graphics, skin, pose) {
        const hands = { down: [72, 72], up: [74, 26], pointing: [8, 46] };
        const shoulder = pose.arm === 'pointing' ? [39, 50] : [61, 50];
        const [handX, handY] = hands[pose.arm];
        graphics.lineStyle(7, 0xe8dcc4).lineBetween(...shoulder, handX, handY);
        graphics.fillStyle(skin).fillCircle(handX, handY, 4.5);
        if (pose.arm === 'pointing') graphics.lineStyle(3, skin).lineBetween(handX, handY, 0, 45);
        if (pose.arm === 'up') {
            graphics.lineStyle(7, 0xe8dcc4).lineBetween(39, 50, 26, 28);
            graphics.fillStyle(skin).fillCircle(26, 28, 4.5);
        }
        if (pose.hasBandage) this.paintBandage(graphics, pose.arm === 'pointing' ? [18, 47] : [70, 67]);
        if (pose.hasBucket) this.paintBucket(graphics, handX, handY);
    }

    paintBandage(graphics, [x, y]) {
        graphics.fillStyle(0xffffff).fillCircle(x, y, 6);
        graphics.fillStyle(0xc03a30).fillCircle(x, y, 2.2);
    }

    paintBucket(graphics, x, y) {
        graphics.lineStyle(2, 0x3a3f42).lineBetween(x - 9, y + 10, x, y).lineBetween(x, y, x + 9, y + 10);
        graphics.fillStyle(0x7a5530).fillRect(x - 10, y + 10, 20, 17);
        graphics.fillStyle(0x6f8a3a).fillEllipse(x, y + 10, 20, 6);
        graphics.fillStyle(0x3a3f42).fillRect(x - 10, y + 16, 20, 2);
    }

    paintHeniek(graphics) {
        const uniform = 0x33508a;
        this.paintShadow(graphics);
        graphics.fillStyle(0x2a2e38).fillRect(37, 80, 11, 22).fillRect(54, 80, 11, 22);
        graphics.fillStyle(this.ink).fillRoundedRect(34, 96, 17, 8, 2).fillRoundedRect(52, 96, 17, 8, 2);
        graphics.fillStyle(uniform).fillEllipse(51, 66, 48, 44).fillRoundedRect(31, 44, 40, 24, 9);
        graphics.fillStyle(this.brass).fillEllipse(32, 48, 15, 7).fillEllipse(70, 48, 15, 7);
        graphics.fillStyle(0x4a3222).fillRect(29, 74, 45, 6);
        graphics.fillStyle(this.brass).fillRect(51, 73, 9, 8);
        for (const y of [51, 58, 65]) graphics.fillCircle(56, y, 2.3);
        graphics.fillStyle(0xe0a080).fillEllipse(51, 32, 27, 27).fillCircle(64, 35, 4);
        graphics.fillStyle(this.ink).fillCircle(54, 29, 1.8).fillCircle(61, 29, 1.8);
        graphics.lineStyle(3, 0x8a8880).lineBetween(50, 25, 56, 27).lineBetween(59, 27, 65, 25);
        graphics.fillStyle(0xb8b4a8).fillTriangle(57, 38, 41, 45, 58, 43).fillTriangle(57, 38, 74, 45, 57, 43);
        graphics.fillStyle(0x243a66).fillEllipse(50, 20, 42, 10).fillRoundedRect(37, 6, 26, 14, 5);
        graphics.fillStyle(0xf0ead8).fillTriangle(38, 14, 20, 0, 44, 6);
        graphics.fillStyle(uniform).fillRoundedRect(64, 53, 15, 10, 4);
        graphics.fillStyle(0xe0a080).fillCircle(80, 58, 5.5);
    }

    paintJudge(graphics) {
        this.paintShadow(graphics);
        graphics.fillStyle(0x1e1a22).fillTriangle(50, 34, 20, 102, 80, 102).fillRoundedRect(31, 44, 39, 32, 9);
        graphics.fillStyle(0xe8e4d8).fillTriangle(46, 46, 60, 46, 53, 66);
        graphics.fillStyle(0xdaa88a).fillEllipse(51, 32, 24, 27);
        graphics.fillStyle(0xd8d4c8).fillEllipse(50, 20, 32, 16).fillEllipse(37, 34, 10, 26).fillEllipse(64, 38, 8, 18);
        graphics.fillStyle(this.ink).fillCircle(53, 30, 1.7).fillCircle(60, 30, 1.7).fillRect(52, 41, 9, 2);
        graphics.lineStyle(2, 0x8a8880).lineBetween(50, 26, 56, 27).lineBetween(58, 27, 63, 26);
        graphics.lineStyle(8, 0x1e1a22).lineBetween(64, 52, 78, 56);
        graphics.fillStyle(0xdaa88a).fillCircle(79, 56, 4.5);
        graphics.lineStyle(4, 0x6a4426).lineBetween(79, 56, 90, 42);
        graphics.fillStyle(0x6a4426).fillRect(83, 34, 14, 10);
    }

    paintTownsman(graphics, isMourning) {
        this.paintShadow(graphics);
        graphics.fillStyle(0x4a3a2c).fillRect(39, 78, 9, 24).fillRect(53, 78, 9, 24);
        graphics.fillStyle(this.ink).fillEllipse(44, 102, 16, 6).fillEllipse(58, 102, 16, 6);
        graphics.fillStyle(0x6a7a4a).fillRoundedRect(34, 44, 32, 40, 7);
        graphics.fillStyle(0x4a3222).fillRect(34, 70, 32, 4);
        graphics.fillStyle(0xd8a27c).fillEllipse(50, 32, 24, 27);
        graphics.fillStyle(this.ink).fillCircle(52, 31, 1.8).fillCircle(59, 31, 1.8);
        if (isMourning) graphics.fillRect(53, 41, 7, 2);
        else graphics.fillEllipse(56, 41, 6, 6);
        graphics.fillStyle(0x8a6a44).fillEllipse(49, 20, 32, 14);
        const hands = isMourning ? [[55, 68], [48, 68]] : [[78, 34], [24, 36]];
        graphics.lineStyle(7, 0x6a7a4a).lineBetween(62, 50, ...hands[0]).lineBetween(38, 50, ...hands[1]);
        graphics.fillStyle(0xd8a27c);
        hands.forEach(([x, y]) => graphics.fillCircle(x, y, 4.5));
    }

    paintKobold(graphics, look, hasKnife, isDead = false) {
        if (!isDead) this.paintShadow(graphics);
        this.paintKoboldBody(graphics, look);
        graphics.fillStyle(look.scales).fillEllipse(50, 30, 26, 24).fillTriangle(56, 22, 56, 40, 82, 34);
        graphics.fillStyle(0xe0cfa0).fillTriangle(39, 22, 46, 18, 33, 5).fillTriangle(48, 19, 54, 20, 50, 4);
        if (isDead) this.deadEyes.paint(graphics, [[57, 27]], 0xffd860);
        else {
            graphics.fillStyle(0xffd860).fillCircle(57, 27, 3.8);
            graphics.fillStyle(this.ink).fillCircle(58, 27, 1.6);
        }
        graphics.lineStyle(2, this.ink).lineBetween(60, 36, 79, 35);
        graphics.lineStyle(3, 0xf0c8b0).lineBetween(47, 34, 47 + look.scarLength * 0.75, 34 + look.scarLength * 0.55);
        this.paintKoboldArm(graphics, look, hasKnife);
    }

    paintHoodedKobold(graphics) {
        this.paintShadow(graphics);
        this.paintKoboldBody(graphics, this.hooded);
        graphics.fillStyle(this.hooded.scales).fillTriangle(54, 24, 54, 40, 80, 34);
        graphics.fillStyle(0x2a2620).fillEllipse(47, 29, 34, 33).fillTriangle(32, 34, 28, 62, 62, 48);
        graphics.fillStyle(0xffd860).fillCircle(58, 28, 3.2);
        this.paintKoboldArm(graphics, this.hooded, true);
    }

    paintKoboldBody(graphics, look) {
        graphics.lineStyle(7, look.shade).lineBetween(40, 78, 22, 90).lineBetween(22, 90, 10, 80);
        graphics.fillStyle(look.shade).fillRect(39, 78, 9, 24).fillRect(54, 78, 9, 24);
        graphics.fillEllipse(45, 102, 18, 6).fillEllipse(60, 102, 18, 6);
        graphics.fillStyle(look.scales).fillEllipse(50, 60, 32, 42);
        graphics.fillStyle(look.belly).fillEllipse(54, 60, 18, 32);
        graphics.fillStyle(look.cloth).fillRoundedRect(35, 72, 31, 14, 3);
        graphics.fillStyle(look.shade).fillCircle(39, 52, 2.5).fillCircle(43, 60, 2.5).fillCircle(38, 65, 2.5);
    }

    paintKoboldArm(graphics, look, hasKnife) {
        graphics.lineStyle(7, look.scales).lineBetween(60, 52, 78, hasKnife ? 54 : 70);
        graphics.fillStyle(look.shade).fillCircle(78, hasKnife ? 54 : 70, 4.5);
        if (!hasKnife) return;
        graphics.fillStyle(this.steel).fillTriangle(78, 50, 80, 56, 102, 46);
        graphics.fillStyle(0x5a3a24).fillCircle(78, 54, 3);
    }
}
