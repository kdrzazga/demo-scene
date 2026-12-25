class MonsterPainter {
    constructor() {
        this.centerX = 50;
        this.groundY = 104;
        this.ink = 0x15100c;
        this.painters = {
            insects: graphics => this.paintInsects(graphics),
            quippers: graphics => this.paintQuippers(graphics),
            lemure: graphics => this.paintLemure(graphics),
            imp: graphics => this.paintImp(graphics),
            ogre: graphics => this.paintOgre(graphics, { skin: 0xb08a62, belly: 0xc6a27a, hide: 0x5e452c, eye: 0xffe08a }),
            risenOgre: graphics => this.paintOgre(graphics, { skin: 0x6c7a68, belly: 0x818f7a, hide: 0x37302a, eye: 0xb070ff }),
            basilisk: graphics => this.paintBasilisk(graphics),
            flameskull: graphics => this.paintFlameskull(graphics),
            troll: graphics => this.paintTroll(graphics),
            chimera: graphics => this.paintChimera(graphics),
            baron: graphics => this.paintBaron(graphics)
        };
    }

    paintShadow(graphics, width) {
        graphics.fillStyle(0x000000, 0.4).fillEllipse(this.centerX, this.groundY, width, 10);
    }

    paintInsects(graphics) {
        const places = [[28, 30], [52, 22], [76, 34], [38, 48], [64, 52], [88, 56], [22, 66], [48, 72], [74, 76], [34, 88], [60, 94], [86, 90]];
        this.paintShadow(graphics, 70);
        for (const [x, y] of places) {
            graphics.lineStyle(1, 0x2c3a1c).lineBetween(x - 7, y - 5, x + 7, y + 5).lineBetween(x - 7, y + 5, x + 7, y - 5);
            graphics.fillStyle(0xd8e6c0, 0.45).fillEllipse(x - 4, y - 6, 9, 5).fillEllipse(x + 4, y - 6, 9, 5);
            graphics.fillStyle(0x5c7a2e).fillEllipse(x, y, 13, 8);
            graphics.fillStyle(0x2c3a1c).fillCircle(x + 6, y, 3);
        }
    }

    paintQuippers(graphics) {
        const places = [[36, 52], [70, 44], [54, 66], [84, 68], [30, 78], [62, 86], [88, 90]];
        graphics.fillStyle(0x2f6a86, 0.55).fillEllipse(this.centerX + 5, 84, 98, 36);
        for (const [x, y] of places) {
            graphics.fillStyle(0x5f93a6).fillTriangle(x - 9, y, x - 19, y - 7, x - 19, y + 7).fillEllipse(x, y, 25, 14);
            graphics.fillStyle(0xc75a44).fillEllipse(x + 1, y + 4, 17, 5);
            graphics.fillStyle(0xf4efe0).fillTriangle(x + 6, y + 1, x + 13, y + 1, x + 9, y + 6);
            graphics.fillStyle(0xffe08a).fillCircle(x + 7, y - 3, 2.2);
            graphics.fillStyle(this.ink).fillCircle(x + 7.5, y - 3, 1);
        }
    }

    paintLemure(graphics) {
        const flesh = 0xb9836c;
        this.paintShadow(graphics, 74);
        graphics.fillStyle(flesh).fillEllipse(50, 92, 68, 26).fillEllipse(50, 70, 44, 52).fillEllipse(53, 42, 29, 32);
        graphics.lineStyle(9, flesh).lineBetween(66, 62, 86, 54).lineBetween(34, 64, 20, 78);
        graphics.fillStyle(0x9a6552).fillEllipse(42, 84, 15, 9).fillEllipse(62, 78, 12, 8).fillEllipse(30, 96, 14, 7);
        graphics.fillStyle(this.ink).fillEllipse(50, 39, 5, 7).fillEllipse(60, 38, 5, 7).fillEllipse(56, 50, 10, 8);
    }

    paintImp(graphics) {
        const red = 0xb23a30;
        const wing = 0x6e2230;
        this.paintShadow(graphics, 44);
        graphics.fillStyle(wing).fillTriangle(44, 52, 6, 22, 20, 66).fillTriangle(56, 52, 86, 16, 82, 56);
        graphics.lineStyle(4, red).lineBetween(42, 78, 24, 86).lineBetween(24, 86, 18, 70);
        graphics.fillStyle(this.ink).fillTriangle(13, 72, 22, 72, 17, 60);
        graphics.lineStyle(6, red).lineBetween(46, 78, 42, 100).lineBetween(56, 78, 60, 100).lineBetween(58, 58, 76, 66);
        graphics.fillStyle(red).fillEllipse(51, 64, 25, 35).fillEllipse(53, 38, 25, 23);
        graphics.fillStyle(0xe6d6b0).fillTriangle(43, 30, 48, 27, 38, 14).fillTriangle(58, 27, 63, 31, 68, 14);
        graphics.fillStyle(0xffe860).fillEllipse(52, 37, 6, 4).fillEllipse(61, 37, 6, 4);
        graphics.fillStyle(this.ink).fillRect(51, 44, 12, 2);
    }

    paintOgre(graphics, colors) {
        this.paintShadow(graphics, 78);
        graphics.fillStyle(0x6b4a2a).fillTriangle(82, 8, 100, 12, 88, 64).fillTriangle(82, 8, 88, 64, 82, 62);
        graphics.fillStyle(0xaab2ba).fillTriangle(98, 14, 108, 18, 97, 22).fillTriangle(95, 28, 105, 32, 94, 36);
        graphics.fillStyle(colors.skin).fillRect(34, 80, 14, 22).fillRect(56, 80, 14, 22);
        graphics.fillEllipse(40, 101, 22, 8).fillEllipse(64, 101, 22, 8).fillEllipse(52, 60, 58, 56);
        graphics.fillStyle(colors.belly).fillEllipse(57, 68, 40, 38);
        graphics.fillStyle(colors.hide).fillRect(26, 80, 52, 11).fillTriangle(26, 91, 46, 91, 34, 99).fillTriangle(50, 91, 76, 91, 64, 100);
        graphics.lineStyle(13, colors.skin).lineBetween(72, 48, 86, 58).lineBetween(30, 48, 20, 74);
        graphics.fillStyle(colors.skin).fillCircle(86, 58, 8).fillCircle(20, 76, 8).fillEllipse(56, 27, 32, 30);
        graphics.fillTriangle(40, 24, 42, 34, 30, 22);
        graphics.fillStyle(colors.eye).fillCircle(58, 24, 2.6).fillCircle(67, 24, 2.6);
        graphics.fillStyle(this.ink).fillCircle(59, 24, 1.1).fillCircle(68, 24, 1.1).fillRect(54, 33, 16, 4).fillRect(54, 18, 17, 2);
        graphics.fillStyle(0xf0e6c8).fillTriangle(55, 34, 59, 34, 57, 28).fillTriangle(65, 34, 69, 34, 67, 28);
    }

    paintBasilisk(graphics) {
        const scales = 0x5f7a4a;
        const dark = 0x42583a;
        this.paintShadow(graphics, 96);
        graphics.lineStyle(10, scales).lineBetween(28, 80, 10, 90).lineBetween(10, 90, 2, 82);
        graphics.lineStyle(7, dark);
        for (const x of [26, 40, 56, 70]) graphics.lineBetween(x, 82, x - 6, 101);
        graphics.fillStyle(scales).fillEllipse(48, 76, 62, 30).fillEllipse(84, 62, 32, 23);
        graphics.fillStyle(dark);
        for (const x of [24, 36, 48, 60, 72]) graphics.fillTriangle(x - 6, 65, x + 6, 65, x, 50);
        graphics.fillStyle(0xf0e6c8).fillTriangle(86, 67, 91, 67, 88, 74).fillTriangle(94, 66, 98, 65, 96, 72);
        graphics.fillStyle(0xa8ffb0).fillCircle(84, 57, 5.5);
        graphics.fillStyle(this.ink).fillEllipse(85, 57, 2, 8);
    }

    paintFlameskull(graphics) {
        graphics.fillStyle(0x000000, 0.3).fillEllipse(this.centerX, this.groundY, 40, 8);
        graphics.fillStyle(0x2f9a4a, 0.75).fillTriangle(24, 56, 78, 56, 38, 4).fillTriangle(32, 48, 82, 52, 64, 0).fillEllipse(51, 54, 60, 46);
        graphics.fillStyle(0x9affa0, 0.8).fillTriangle(32, 50, 60, 48, 46, 16).fillTriangle(48, 48, 74, 50, 66, 18);
        graphics.fillStyle(0xe2d9c0).fillEllipse(51, 54, 42, 40).fillRoundedRect(40, 66, 25, 15, 4);
        graphics.fillStyle(this.ink).fillEllipse(46, 54, 11, 12).fillEllipse(62, 54, 11, 12).fillTriangle(54, 60, 58, 67, 51, 67);
        graphics.fillStyle(0x7dff8a).fillCircle(46, 54, 3).fillCircle(62, 54, 3);
        graphics.lineStyle(1.5, this.ink).lineBetween(41, 73, 64, 73);
        for (const x of [46, 52, 58]) graphics.lineBetween(x, 69, x, 78);
    }

    paintTroll(graphics) {
        const skin = 0x5f8a5a;
        this.paintShadow(graphics, 66);
        graphics.lineStyle(11, skin).lineBetween(44, 72, 36, 88).lineBetween(36, 88, 40, 101).lineBetween(58, 72, 66, 87).lineBetween(66, 87, 62, 101);
        graphics.fillStyle(skin).fillEllipse(39, 102, 20, 7).fillEllipse(66, 102, 20, 7).fillEllipse(51, 54, 38, 48);
        graphics.fillStyle(0x7ba372).fillEllipse(56, 58, 20, 34);
        graphics.fillStyle(0x6a3a2a).fillRect(33, 70, 36, 7).fillTriangle(40, 77, 64, 77, 53, 91);
        graphics.lineStyle(8, skin).lineBetween(34, 42, 20, 62).lineBetween(20, 62, 26, 86).lineBetween(68, 42, 86, 58).lineBetween(86, 58, 94, 78);
        graphics.lineStyle(2, 0xe8e0c0).lineBetween(24, 86, 20, 98).lineBetween(28, 87, 28, 99).lineBetween(92, 78, 90, 92).lineBetween(96, 78, 100, 91);
        graphics.fillStyle(skin).fillEllipse(58, 25, 27, 26).fillTriangle(66, 24, 66, 33, 84, 34);
        graphics.fillStyle(0x1e1a18).fillEllipse(51, 14, 27, 13).fillTriangle(38, 14, 48, 14, 34, 52).fillTriangle(44, 18, 52, 18, 44, 44);
        graphics.fillStyle(0xffd860).fillCircle(62, 23, 2.8);
        graphics.fillStyle(this.ink).fillCircle(63, 23, 1.2).fillRect(57, 32, 13, 4);
        graphics.fillStyle(0xf0e6c8).fillTriangle(59, 32, 62, 32, 60.5, 36).fillTriangle(65, 32, 68, 32, 66.5, 36);
    }

    paintBaron(graphics) {
        const red = 0xb5281e;
        const dark = 0x6f1512;
        const belly = 0xe0a060;
        this.paintShadow(graphics, 102);
        graphics.fillStyle(dark).fillTriangle(40, 58, 2, 8, 12, 64).fillTriangle(44, 56, 16, 2, 60, 46);
        graphics.lineStyle(2, red).lineBetween(42, 58, 2, 8).lineBetween(46, 56, 16, 2);
        graphics.lineStyle(8, red).lineBetween(22, 86, 8, 98).lineBetween(8, 98, 2, 88);
        graphics.fillStyle(dark).fillTriangle(0, 90, 8, 88, 1, 78);
        graphics.fillStyle(red).fillEllipse(42, 78, 58, 38).fillEllipse(26, 94, 28, 16).fillEllipse(32, 101, 24, 7);
        graphics.fillStyle(belly).fillEllipse(56, 82, 24, 28);
        graphics.lineStyle(15, red).lineBetween(58, 68, 70, 42);
        graphics.fillStyle(red).fillCircle(58, 68, 8).fillCircle(70, 40, 9).fillEllipse(77, 34, 30, 20).fillEllipse(92, 39, 20, 12);
        graphics.fillStyle(0xe6d6b0).fillTriangle(66, 28, 72, 25, 56, 10).fillTriangle(72, 26, 78, 25, 68, 8);
        graphics.fillStyle(0xf4efe0).fillTriangle(86, 44, 90, 44, 88, 50).fillTriangle(94, 43, 98, 42, 96, 48);
        graphics.fillStyle(0xffe860).fillEllipse(81, 31, 7, 5);
        graphics.fillStyle(this.ink).fillEllipse(82, 31, 2, 5).fillCircle(99, 36, 1.4);
        graphics.lineStyle(9, red).lineBetween(62, 82, 80, 97);
        graphics.fillStyle(red).fillEllipse(86, 99, 20, 10);
        graphics.fillStyle(0xe6d6b0).fillTriangle(90, 97, 91, 103, 99, 103).fillTriangle(86, 100, 86, 105, 94, 105);
        graphics.fillStyle(0xff2a3a).fillCircle(81, 96, 2.2);
        graphics.fillStyle(0x2ad06a).fillCircle(86, 95.5, 2.2);
        graphics.fillStyle(0x3a7aff).fillCircle(91, 96.5, 2.2);
    }

    paintChimera(graphics) {
        const lion = 0xc08a48;
        const mane = 0x7a4a24;
        const goat = 0x8d857a;
        const dragon = 0xa8362a;
        this.paintShadow(graphics, 100);
        graphics.fillStyle(0x6e2230).fillTriangle(40, 56, 4, 14, 14, 62).fillTriangle(44, 54, 22, 4, 58, 40);
        graphics.lineStyle(4, lion).lineBetween(18, 74, 4, 84);
        graphics.fillStyle(mane).fillCircle(4, 86, 5);
        graphics.fillStyle(lion).fillEllipse(44, 72, 58, 32);
        for (const x of [20, 32, 56, 68]) graphics.fillRect(x, 78, 9, 22).fillEllipse(x + 5, 101, 14, 7);
        graphics.lineStyle(10, dragon).lineBetween(54, 60, 62, 28);
        graphics.fillStyle(dragon).fillEllipse(68, 22, 24, 15).fillTriangle(74, 16, 74, 28, 92, 24);
        graphics.fillStyle(0xe6d6b0).fillTriangle(58, 18, 63, 15, 52, 6);
        graphics.lineStyle(9, goat).lineBetween(46, 60, 40, 38);
        graphics.fillStyle(goat).fillEllipse(42, 34, 20, 14).fillTriangle(46, 40, 52, 38, 50, 48);
        graphics.lineStyle(4, 0xe6d6b0).lineBetween(36, 29, 28, 18).lineBetween(28, 18, 20, 24);
        graphics.fillStyle(mane).fillCircle(78, 62, 20);
        graphics.fillStyle(lion).fillEllipse(83, 63, 25, 23).fillEllipse(92, 68, 13, 10);
        graphics.fillStyle(0xffe860).fillCircle(84, 58, 2.6).fillCircle(71, 20, 2.2).fillCircle(45, 32, 2);
        graphics.fillStyle(this.ink).fillCircle(85, 58, 1.1).fillEllipse(97, 65, 4, 3).fillRect(84, 71, 13, 2);
        graphics.fillStyle(0xf4efe0).fillTriangle(87, 72, 90, 72, 88.5, 78);
    }
}
