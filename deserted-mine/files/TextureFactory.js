class TextureFactory {
    constructor(scene) {
        this.scene = scene;
        this.width = 110;
        this.height = 110;
        this.detail = 2;
        this.centerX = 50;
        this.groundY = 104;
        this.steel = 0xaab2ba;
        this.wood = 0x7a5530;
        this.bone = 0xd8ceb4;
        this.looks = {
            zawisza: { skin: 0xd9a878, armor: 0x23252b, trim: 0x4a4e58, legs: 0x191a1f, headgear: 'greathelm', weapon: 'sword', shield: 0x2f323a },
            palladyn: { skin: 0xe0b088, armor: 0xc8ccd2, trim: 0xe8b64c, legs: 0x8d939c, headgear: 'crest', weapon: 'axe', shield: 0xf0ead8 },
            necromancer: { skin: 0xc9b8b0, armor: 0x2c2636, trim: 0x8a4ac0, legs: 0x1d1926, headgear: 'crest', weapon: 'axe', shield: 0x3a2f4a },
            lump: { skin: 0xd8a070, armor: 0x7d8288, trim: 0x8a5a32, legs: 0x54402c, headgear: 'curls', hair: 0x6b4022, weapon: 'axe' },
            dwarfSg: { skin: 0xcf9870, armor: 0x7f868e, trim: 0x36597a, legs: 0x3b3f46, headgear: 'cap', beard: 0x4a3324, weapon: 'sword', shield: 0x36597a },
            lovelas: { skin: 0xecc9a4, armor: 0x47703f, trim: 0x8a6a3a, legs: 0x54432e, headgear: 'longHair', hair: 0xe6cf86, ears: true, weapon: 'crossbow' },
            kuba: { skin: 0x5c5870, armor: 0x35283f, trim: 0x6a4a7c, legs: 0x211b29, headgear: 'hood', hair: 0xe8e6ee, ears: true, weapon: 'bow' },
            goblinG: { skin: 0x7f9a48, armor: 0x6a4a2c, trim: 0x94703e, legs: 0x3d2f20, headgear: 'bald', ears: true, weapon: 'bow' },
            durgin: { skin: 0xc98f68, armor: 0x767d85, trim: 0x8c3a2a, legs: 0x3f342a, headgear: 'cap', beard: 0x8f3f20, weapon: 'bow' },
            tolek: { skin: 0xdba27c, armor: 0x7a5c3a, trim: 0x5a4228, legs: 0x4a3c2c, headgear: 'minerHat', beard: 0xb08a4c, weapon: 'crossbow' },
            oldMiner: { skin: 0xd0a080, armor: 0x5a4a3c, trim: 0x3f342a, legs: 0x33291f, headgear: 'minerHat', beard: 0xd8d4cc, weapon: 'mug' },
            innkeeper: { skin: 0xe0b088, armor: 0xd8d0bc, trim: 0x7a4a2c, legs: 0x4a3420, headgear: 'curls', hair: 0x5a3a22, weapon: 'mug' }
        };
        this.headgearPainters = {
            greathelm: (graphics, look) => this.paintGreathelm(graphics, look),
            crest: (graphics, look) => this.paintCrestedHelm(graphics, look),
            curls: (graphics, look) => this.paintCurls(graphics, look),
            cap: (graphics, look) => this.paintIronCap(graphics, look),
            longHair: (graphics, look) => this.paintLongHair(graphics, look),
            hood: (graphics, look) => this.paintHood(graphics, look),
            minerHat: graphics => this.paintMinerHat(graphics),
            bald: () => {}
        };
        this.weaponPainters = {
            sword: graphics => this.paintSword(graphics),
            axe: graphics => this.paintAxe(graphics),
            bow: graphics => this.paintBow(graphics),
            crossbow: graphics => this.paintCrossbow(graphics),
            mug: graphics => this.paintMug(graphics)
        };
    }

    createAll() {
        for (const [key, look] of Object.entries(this.looks)) {
            this.draw(key, graphics => this.paintPerson(graphics, look));
        }
        this.draw('skeleton', graphics => this.paintSkeleton(graphics));
        this.draw('notice', graphics => this.paintNotice(graphics));
        this.draw('kobold', graphics => this.paintKobold(graphics));
        this.draw('bats', graphics => this.paintBats(graphics));
        this.draw('rats', graphics => this.paintRats(graphics));
        for (const [key, painter] of Object.entries(new MonsterPainter().painters)) this.draw(key, painter);
    }

    draw(key, painter) {
        if (this.scene.textures.exists(key)) return;
        const width = this.width * this.detail;
        const height = this.height * this.detail;
        const rawKey = `${key}-raw`;
        const graphics = this.scene.make.graphics({ add: false }).setScale(this.detail);
        painter(graphics);
        graphics.generateTexture(rawKey, width, height);
        graphics.destroy();
        new FigureFinisher(this.scene.textures).finish(rawKey, key, width, height);
    }

    addFigure(look, x, y, size) {
        return this.scene.add.image(x, y, look).setOrigin(0.5, 0.96).setScale(this.scaleFor(size));
    }

    scaleFor(size) {
        return size / this.detail;
    }

    paintPerson(graphics, look) {
        this.paintShadow(graphics);
        this.paintLegs(graphics, look);
        this.paintTorso(graphics, look);
        this.paintHead(graphics, look);
        this.headgearPainters[look.headgear](graphics, look);
        if (look.beard) this.paintBeard(graphics, look);
        this.weaponPainters[look.weapon](graphics);
        this.paintHand(graphics, look);
        if (look.shield) this.paintShield(graphics, look);
    }

    paintShadow(graphics) {
        graphics.fillStyle(0x000000, 0.4).fillEllipse(this.centerX, this.groundY, 56, 10);
    }

    paintLegs(graphics, look) {
        graphics.fillStyle(look.legs).fillRect(38, 76, 10, 26).fillRect(53, 76, 10, 26);
        graphics.fillStyle(0x1a130d).fillRoundedRect(36, 97, 15, 7, 2).fillRoundedRect(51, 97, 15, 7, 2);
    }

    paintTorso(graphics, look) {
        graphics.fillStyle(look.armor).fillRoundedRect(33, 44, 34, 38, 7);
        graphics.fillStyle(look.trim).fillRect(34, 70, 32, 5).fillEllipse(35, 50, 13, 13).fillEllipse(65, 50, 13, 13);
        graphics.fillStyle(0x000000, 0.18).fillRect(34, 47, 8, 32);
    }

    paintHead(graphics, look) {
        if (look.ears) {
            graphics.fillStyle(look.skin).fillTriangle(40, 27, 40, 35, 24, 23).fillTriangle(61, 27, 61, 35, 73, 23);
        }
        graphics.fillStyle(look.skin).fillEllipse(50, 32, 24, 27);
        graphics.fillStyle(0x15100c).fillCircle(52, 31, 1.8).fillCircle(59, 31, 1.8);
    }

    paintBeard(graphics, look) {
        graphics.fillStyle(look.beard).fillTriangle(38, 36, 64, 36, 53, 66).fillEllipse(51, 41, 26, 14);
        graphics.fillStyle(0x3a1d14).fillRect(51, 38, 8, 2);
    }

    paintGreathelm(graphics, look) {
        graphics.fillStyle(look.armor).fillRoundedRect(36, 14, 29, 33, 7);
        graphics.fillStyle(look.trim).fillRect(48, 15, 4, 31).fillRect(37, 27, 28, 7);
        graphics.fillStyle(0x000000).fillRect(48, 29, 16, 3);
    }

    paintCrestedHelm(graphics, look) {
        graphics.fillStyle(look.armor).fillEllipse(50, 23, 30, 22).fillRect(35, 23, 7, 18);
        graphics.fillStyle(0xb23a30).fillTriangle(34, 20, 54, 4, 60, 15);
        graphics.fillStyle(look.trim).fillRect(35, 24, 30, 3);
    }

    paintCurls(graphics, look) {
        graphics.fillStyle(look.hair);
        for (const [x, y] of [[38, 24], [43, 18], [51, 16], [58, 19], [62, 25], [37, 32]]) graphics.fillCircle(x, y, 6);
    }

    paintIronCap(graphics, look) {
        graphics.fillStyle(look.armor).fillEllipse(50, 23, 30, 20);
        graphics.fillStyle(look.trim).fillRect(35, 23, 30, 4);
    }

    paintLongHair(graphics, look) {
        graphics.fillStyle(look.hair).fillEllipse(48, 21, 27, 15).fillRoundedRect(35, 20, 9, 36, 4);
    }

    paintHood(graphics, look) {
        graphics.fillStyle(look.armor).fillEllipse(47, 23, 34, 24).fillRoundedRect(31, 22, 12, 28, 5);
        graphics.fillStyle(look.hair).fillTriangle(44, 26, 58, 24, 47, 33);
    }

    paintMinerHat(graphics) {
        graphics.fillStyle(0x8a6a34).fillEllipse(50, 21, 28, 18).fillRect(33, 22, 36, 4);
        graphics.fillStyle(0xffe08a).fillCircle(60, 18, 4);
    }

    paintHand(graphics, look) {
        graphics.fillStyle(look.armor).fillRoundedRect(62, 52, 15, 8, 3);
        graphics.fillStyle(look.skin).fillCircle(78, 56, 5);
    }

    paintShield(graphics, look) {
        graphics.fillStyle(look.shield).fillRoundedRect(20, 52, 22, 20, 4).fillTriangle(20, 69, 42, 69, 31, 86);
        graphics.lineStyle(2, look.trim).lineBetween(31, 54, 31, 82).lineBetween(22, 63, 40, 63);
    }

    paintSword(graphics) {
        graphics.fillStyle(this.steel).fillRect(76, 14, 5, 40).fillTriangle(76, 14, 81, 14, 78.5, 6);
        graphics.fillStyle(0x8a6a34).fillRect(70, 50, 17, 4).fillRect(77, 54, 4, 10);
    }

    paintAxe(graphics) {
        graphics.fillStyle(this.wood).fillRect(76, 20, 4, 50);
        graphics.fillStyle(this.steel).fillTriangle(80, 24, 97, 14, 97, 42).fillTriangle(76, 24, 68, 19, 68, 33);
    }

    paintBow(graphics) {
        graphics.lineStyle(4, this.wood).beginPath().arc(66, 55, 30, -1.1, 1.1).strokePath();
        graphics.lineStyle(1, 0xe8e0cc).lineBetween(80, 28, 80, 82);
    }

    paintCrossbow(graphics) {
        graphics.fillStyle(this.wood).fillRect(66, 53, 32, 5);
        graphics.lineStyle(4, this.steel).lineBetween(90, 40, 95, 55).lineBetween(95, 55, 90, 71);
        graphics.lineStyle(1, 0xe8e0cc).lineBetween(90, 40, 78, 55).lineBetween(78, 55, 90, 71);
    }

    paintMug(graphics) {
        graphics.fillStyle(0x8a6a34).fillRoundedRect(74, 40, 16, 20, 3);
        graphics.fillStyle(0xfff8e8).fillEllipse(82, 40, 18, 8);
        graphics.lineStyle(3, 0x8a6a34).lineBetween(90, 45, 96, 47).lineBetween(96, 47, 96, 54).lineBetween(96, 54, 90, 56);
    }

    paintNotice(graphics) {
        graphics.fillStyle(0xd9c79a).fillRect(22, 14, 66, 84);
        graphics.fillStyle(0x7a2f22).fillCircle(55, 20, 4);
        graphics.fillStyle(0x3a2716);
        for (const [y, width] of [[34, 48], [46, 40], [58, 50], [70, 36], [82, 44]]) graphics.fillRect(55 - width / 2, y, width, 4);
    }

    paintKobold(graphics) {
        const scales = 0x9c4630;
        const belly = 0xc98a5a;
        this.paintShadow(graphics);
        graphics.lineStyle(7, scales).lineBetween(40, 78, 22, 88).lineBetween(22, 88, 12, 80);
        graphics.fillStyle(scales).fillRect(40, 76, 8, 24).fillRect(54, 76, 8, 24).fillEllipse(44, 101, 16, 7).fillEllipse(58, 101, 16, 7);
        graphics.fillStyle(scales).fillEllipse(50, 64, 30, 36);
        graphics.fillStyle(belly).fillEllipse(54, 65, 17, 28);
        graphics.fillStyle(0x6a5a34).fillRect(37, 74, 27, 9);
        graphics.fillStyle(scales).fillEllipse(50, 36, 25, 23).fillTriangle(56, 29, 56, 45, 80, 40);
        graphics.fillStyle(0xe0cfa0).fillTriangle(40, 28, 46, 24, 34, 12).fillTriangle(48, 25, 54, 26, 50, 11);
        graphics.fillStyle(0xffd860).fillCircle(57, 34, 3.5);
        graphics.fillStyle(0x15100c).fillCircle(58, 34, 1.5);
        graphics.lineStyle(7, scales).lineBetween(58, 56, 78, 60);
        graphics.fillStyle(this.steel).fillTriangle(77, 57, 77, 63, 98, 52);
    }

    paintBats(graphics) {
        const places = [[30, 26], [64, 18], [84, 42], [48, 48], [22, 60], [70, 68], [44, 80]];
        graphics.fillStyle(0x000000, 0.3).fillEllipse(this.centerX, this.groundY, 70, 9);
        for (const [x, y] of places) {
            graphics.fillStyle(0x4c3a52).fillTriangle(x, y - 3, x - 19, y - 9, x - 11, y + 7).fillTriangle(x, y - 3, x + 19, y - 9, x + 11, y + 7);
            graphics.fillStyle(0x33263a).fillEllipse(x, y, 10, 13).fillTriangle(x - 5, y - 4, x - 1, y - 5, x - 5, y - 12).fillTriangle(x + 5, y - 4, x + 1, y - 5, x + 5, y - 12);
            graphics.fillStyle(0xff6a4a).fillCircle(x - 2, y - 2, 1.3).fillCircle(x + 2, y - 2, 1.3);
        }
    }

    paintRats(graphics) {
        const places = [[34, 74], [66, 70], [22, 88], [52, 86], [80, 88], [38, 99], [68, 100]];
        this.paintShadow(graphics);
        for (const [index, [x, y]] of places.entries()) {
            graphics.lineStyle(2, 0xb98a80).lineBetween(x - 12, y, x - 26, y - 5);
            graphics.fillStyle(index % 2 === 0 ? 0x6e5c4c : 0x574638).fillEllipse(x, y, 27, 15).fillEllipse(x + 13, y - 2, 13, 10);
            graphics.fillStyle(0xb98a80).fillCircle(x + 9, y - 7, 3).fillCircle(x + 20, y - 1, 1.6);
            graphics.fillStyle(0xff5a3a).fillCircle(x + 15, y - 3, 1.4);
        }
    }

    paintSkeleton(graphics) {
        this.paintShadow(graphics);
        graphics.lineStyle(5, this.bone)
            .lineBetween(47, 74, 42, 89).lineBetween(42, 89, 41, 102)
            .lineBetween(54, 74, 59, 88).lineBetween(59, 88, 60, 102)
            .lineBetween(38, 48, 31, 62).lineBetween(31, 62, 36, 74)
            .lineBetween(62, 48, 70, 58).lineBetween(70, 58, 78, 56);
        graphics.fillStyle(this.bone).fillRect(48, 42, 5, 32).fillRoundedRect(41, 70, 19, 7, 3)
            .fillRect(37, 45, 27, 4).fillCircle(78, 56, 4);
        graphics.lineStyle(3, this.bone);
        for (const y of [52, 58, 64]) graphics.lineBetween(40, y, 61, y);
        graphics.fillStyle(this.bone).fillEllipse(51, 27, 25, 24).fillRoundedRect(45, 33, 16, 10, 3);
        graphics.fillStyle(0x120c08).fillCircle(48, 27, 4).fillCircle(58, 27, 4).fillTriangle(53, 30, 55, 34, 51, 34);
        graphics.fillStyle(0xf08a3c).fillCircle(48, 27, 1.5).fillCircle(58, 27, 1.5);
        graphics.lineStyle(1, 0x120c08).lineBetween(47, 38, 60, 38).lineBetween(50, 36, 50, 41).lineBetween(56, 36, 56, 41);
        graphics.fillStyle(0x8c7f6c).fillRect(76, 22, 4, 32).fillTriangle(76, 22, 80, 22, 78, 15);
        graphics.fillStyle(0x5a4630).fillRect(72, 51, 12, 3);
    }
}
