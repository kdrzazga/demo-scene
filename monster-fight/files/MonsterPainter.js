class MonsterPainter {
    constructor(scene) {
        this.scene = scene;
        this.outline = 0x1a120c;
        this.outlineWidth = 3;
        this.painters = {
            'Wawel Dragon': pen => this.paintDragon(pen),
            'Donkey Monkey': pen => this.paintDonkeyMonkey(pen),
            'Basilisk': pen => this.paintBasilisk(pen),
            'Golden Duck': pen => this.paintGoldenDuck(pen),
            'Bat Cat': pen => this.paintBatCat(pen),
            'Mole Troll': pen => this.paintMoleTroll(pen)
        };
    }

    paint(monsterName) {
        const pen = this.scene.add.graphics();
        this.painters[monsterName](pen);
        return pen;
    }

    oval(pen, x, y, width, height, colour) {
        const border = this.outlineWidth * 2;
        pen.fillStyle(this.outline).fillEllipse(x, y, width + border, height + border);
        pen.fillStyle(colour).fillEllipse(x, y, width, height);
    }

    limb(pen, points, startRadius, endRadius, colour) {
        const joints = new Phaser.Curves.Spline(points).getPoints(40);
        const radiusAt = index => startRadius + (endRadius - startRadius) * index / (joints.length - 1);
        pen.fillStyle(this.outline);
        joints.forEach((joint, index) => pen.fillCircle(joint.x, joint.y, radiusAt(index) + this.outlineWidth));
        pen.fillStyle(colour);
        joints.forEach((joint, index) => pen.fillCircle(joint.x, joint.y, radiusAt(index)));
    }

    shape(pen, corners, colour) {
        const points = corners.map(([x, y]) => new Phaser.Math.Vector2(x, y));
        pen.fillStyle(colour).fillPoints(points, true);
        pen.lineStyle(this.outlineWidth, this.outline).strokePoints(points, true);
    }

    line(pen, points, width, colour) {
        pen.lineStyle(width, colour).strokePoints(new Phaser.Curves.Spline(points).getPoints(20));
    }

    eye(pen, x, y, radius) {
        this.oval(pen, x, y, radius * 2, radius * 2, 0xffffff);
        pen.fillStyle(this.outline).fillCircle(x + radius * 0.3, y, radius * 0.5);
    }

    claws(pen, x, y, directionX, directionY) {
        for (const spread of [-5, 0, 5]) {
            pen.lineStyle(3, 0xe8dcb8).lineBetween(x + spread * directionY, y + spread * directionX,
                x + spread * directionY * 1.6 + directionX * 10, y + spread * directionX * 1.6 + directionY * 10);
        }
    }

    paintDragon(pen) {
        const bronze = 0x6f7d5a;
        const darkBronze = 0x48543f;
        const patina = 0x9fb08a;
        const stone = 0xb9b2a2;
        this.shape(pen, [[-62, 108], [-52, 94], [-22, 88], [24, 89], [52, 95], [62, 108]], stone);
        this.limb(pen, [-14, 56, -46, 84, -84, 76, -96, 44], 10, 2, bronze);
        this.shape(pen, [[-8, -8], [-44, -70], [-74, -84], [-66, -58], [-84, -44], [-64, -34], [-70, -12], [-44, -8], [-24, 16]], darkBronze);
        this.line(pen, [-8, -6, -40, -44, -74, -84], 4, bronze);
        this.line(pen, [-10, 0, -44, -30, -84, -44], 3, bronze);
        this.line(pen, [-14, 8, -42, -8, -70, -12], 3, bronze);
        this.limb(pen, [-12, 48, 8, 60, -14, 76, 0, 88], 9, 5, darkBronze);
        this.claws(pen, 4, 89, 1, 0);
        this.limb(pen, [-4, -4, 26, -14, 40, -34], 5, 3, darkBronze);
        this.claws(pen, 41, -36, 0.6, -0.8);
        for (const [x, y] of [[-29, 40], [-31, 20], [-24, 0], [-13, -18], [-13, -38], [-8, -56], [4, -72]]) {
            this.shape(pen, [[x + 6, y - 7], [x - 13, y - 9], [x + 6, y + 8]], patina);
        }
        this.limb(pen, [-10, 50, -15, 18, 2, -14], 17, 12, bronze);
        this.limb(pen, [2, -14, -3, -44, 10, -66, 32, -82], 10, 8, bronze);
        for (const y of [-6, 4, 14, 24, 34]) {
            this.line(pen, [-20, y - 3, -4, y + 5, 7, y - 2], 3, patina);
        }
        this.limb(pen, [-8, 50, 26, 58, 4, 76, 22, 88], 11, 5, bronze);
        this.claws(pen, 26, 89, 1, 0);
        this.limb(pen, [0, 0, 28, 14, 54, -4], 6, 4, bronze);
        this.claws(pen, 56, -6, 0.8, -0.6);
        this.limb(pen, [-4, 20, 24, 34, 46, 22], 5, 3, bronze);
        this.claws(pen, 48, 21, 0.9, -0.4);
        this.limb(pen, [30, -90, 14, -100, -6, -104], 5, 1, patina);
        this.shape(pen, [[36, -78], [84, -66], [80, -59], [42, -66], [30, -74]], bronze);
        this.shape(pen, [[26, -92], [44, -100], [62, -93], [90, -92], [94, -84], [58, -80], [36, -74], [24, -80]], bronze);
        for (const x of [60, 70, 80, 88]) {
            pen.fillStyle(0xffffff).fillTriangle(x - 3, -83, x + 3, -84, x, -75);
        }
        for (const x of [62, 72, 80]) {
            pen.fillStyle(0xffffff).fillTriangle(x - 3, -70, x + 3, -69, x, -76);
        }
        pen.fillStyle(this.outline).fillCircle(86, -88, 2);
        this.oval(pen, 46, -90, 9, 7, 0xffb52e);
        pen.fillStyle(this.outline).fillCircle(47, -90, 2);
    }

    paintBasilisk(pen) {
        const purple = 0x6b4a8c;
        const lilac = 0xa98bc4;
        const red = 0xd23b34;
        const yellow = 0xf0b83a;
        this.limb(pen, [-20, 58, -66, 84, -92, 56, -70, 34, -84, 14], 18, 3, purple);
        this.shape(pen, [[-16, 8], [-62, -48], [-60, -22], [-80, -20], [-62, 0], [-72, 14], [-26, 38]], 0x3f7d6b);
        this.limb(pen, [-14, 66, -18, 84, -12, 98], 6, 5, yellow);
        this.limb(pen, [18, 66, 16, 84, 22, 98], 6, 5, yellow);
        this.claws(pen, -8, 100, 1, 0);
        this.claws(pen, 26, 100, 1, 0);
        this.oval(pen, 0, 36, 84, 82, purple);
        this.oval(pen, 14, 42, 46, 58, lilac);
        this.limb(pen, [8, 8, 2, -26, 18, -56], 20, 17, purple);
        for (const [x, y] of [[4, -82], [18, -92], [34, -86]]) {
            this.oval(pen, x, y, 20, 26, red);
        }
        this.oval(pen, 22, -60, 58, 48, purple);
        this.shape(pen, [[46, -72], [88, -56], [46, -52]], yellow);
        this.shape(pen, [[46, -52], [78, -48], [44, -40]], yellow);
        this.oval(pen, 48, -28, 14, 24, red);
        this.oval(pen, 32, -66, 26, 26, 0xf6ff8a);
        pen.lineStyle(3, red).strokeCircle(32, -66, 8);
        pen.fillStyle(this.outline).fillCircle(32, -66, 4);
    }

    paintGoldenDuck(pen) {
        const gold = 0xf2c230;
        const darkGold = 0xc98f1c;
        const orange = 0xe8772e;
        this.shape(pen, [[-54, 40], [-96, 4], [-82, 44], [-94, 58], [-46, 72]], darkGold);
        this.limb(pen, [-14, 76, -14, 88, -12, 98], 5, 5, orange);
        this.limb(pen, [18, 76, 18, 88, 20, 98], 5, 5, orange);
        this.oval(pen, -6, 101, 36, 10, orange);
        this.oval(pen, 28, 101, 36, 10, orange);
        this.oval(pen, -6, 42, 118, 82, gold);
        this.limb(pen, [30, 26, 38, -6, 28, -36], 20, 17, gold);
        this.shape(pen, [[-44, 24], [6, 22], [18, 44], [-8, 64], [-30, 58], [-52, 62]], darkGold);
        this.oval(pen, 30, -46, 62, 54, gold);
        this.shape(pen, [[52, -54], [92, -48], [94, -38], [54, -34]], orange);
        this.line(pen, [54, -43, 74, -40, 92, -43], 2, this.outline);
        this.eye(pen, 42, -56, 8);
        this.shape(pen, [[8, -70], [2, -102], [18, -86], [29, -108], [39, -86], [55, -100], [50, -70]], 0xffe98a);
        for (const [x, colour] of [[18, 0xd23b34], [29, 0x3b7fd2], [40, 0xd23b34]]) {
            pen.fillStyle(colour).fillCircle(x, -77, 4);
        }
        this.oval(pen, 62, 58, 36, 38, 0x8a5a34);
        this.line(pen, [50, 44, 62, 48, 74, 44], 4, 0xf6ecd4);
        this.oval(pen, 62, 62, 14, 14, gold);
    }

    paintBatCat(pen) {
        const fur = 0x4a4560;
        const darkFur = 0x2f2b40;
        const pink = 0xe39ab0;
        this.shape(pen, [[-20, 6], [-54, -66], [-98, -74], [-88, -40], [-98, -10], [-74, -12], [-66, 18], [-46, 4], [-28, 30]], darkFur);
        this.shape(pen, [[20, 6], [54, -66], [98, -74], [88, -40], [98, -10], [74, -12], [66, 18], [46, 4], [28, 30]], darkFur);
        this.line(pen, [-20, 4, -54, -30, -98, -74], 3, fur);
        this.line(pen, [20, 4, 54, -30, 98, -74], 3, fur);
        this.limb(pen, [-22, 80, -62, 90, -76, 58, -58, 40], 8, 5, fur);
        this.oval(pen, 0, 52, 70, 90, fur);
        this.oval(pen, 4, 58, 36, 60, 0x8c86a8);
        this.oval(pen, -18, 96, 36, 20, fur);
        this.oval(pen, 22, 96, 36, 20, fur);
        this.shape(pen, [[-34, -42], [-36, -92], [-4, -62]], fur);
        this.shape(pen, [[42, -42], [44, -92], [12, -62]], fur);
        this.shape(pen, [[-28, -56], [-30, -78], [-14, -62]], pink);
        this.shape(pen, [[36, -56], [38, -78], [22, -62]], pink);
        this.oval(pen, 4, -28, 84, 68, fur);
        this.oval(pen, -12, -34, 22, 20, 0xffd84a);
        this.oval(pen, 24, -34, 22, 20, 0xffd84a);
        pen.fillStyle(this.outline).fillEllipse(-10, -34, 6, 17).fillEllipse(26, -34, 6, 17);
        pen.fillStyle(pink).fillTriangle(2, -21, 14, -21, 8, -14);
        this.line(pen, [-10, -10, 0, -6, 8, -12, 16, -6, 26, -10], 3, this.outline);
        pen.fillStyle(0xffffff).fillTriangle(-6, -8, 2, -7, -2, 6).fillTriangle(14, -7, 22, -8, 18, 6);
        for (const y of [-20, -12]) {
            this.line(pen, [-22, y, -38, y - 2, -54, y - 5], 2, 0xcfc9e0);
            this.line(pen, [38, y, 52, y - 2, 66, y - 5], 2, 0xcfc9e0);
        }
    }

    paintMoleTroll(pen) {
        const hide = 0x6d7a4c;
        const fur = 0x4b3d33;
        const pink = 0xe58f8f;
        this.limb(pen, [-44, 4, -74, 34, -72, 68], 17, 15, hide);
        this.oval(pen, -28, 94, 54, 28, hide);
        this.oval(pen, 30, 94, 54, 28, hide);
        this.oval(pen, 0, 40, 124, 116, hide);
        this.oval(pen, 10, 50, 82, 80, 0x98a56f);
        this.shape(pen, [[-54, 72], [56, 72], [44, 96], [22, 86], [4, 100], [-18, 86], [-40, 98]], 0x7a4e2c);
        this.oval(pen, 6, -44, 88, 74, fur);
        this.shape(pen, [[-26, -66], [-34, -98], [-10, -80], [0, -106], [12, -80], [34, -100], [34, -68]], fur);
        this.oval(pen, 16, -34, 66, 46, hide);
        this.limb(pen, [32, -40, 56, -42, 74, -36], 15, 10, pink);
        this.oval(pen, 82, -34, 20, 22, 0xd96a72);
        this.oval(pen, 6, -52, 10, 10, 0xffffff);
        this.oval(pen, 26, -56, 10, 10, 0xffffff);
        pen.fillStyle(this.outline).fillCircle(8, -52, 3).fillCircle(28, -56, 3);
        this.line(pen, [0, -20, 22, -12, 44, -20], 3, this.outline);
        this.shape(pen, [[8, -16], [18, -14], [12, -30]], 0xf6ecd4);
        this.shape(pen, [[28, -14], [38, -17], [35, -31]], 0xf6ecd4);
        this.limb(pen, [44, 10, 72, 28, 74, 2], 17, 15, hide);
        for (const x of [62, 72, 82, 92]) {
            this.shape(pen, [[x - 5, -10], [x + 5, -10], [x + 3, -30]], 0xf6ecd4);
        }
        for (const x of [-86, -76, -66, -56]) {
            this.shape(pen, [[x - 5, 78], [x + 5, 78], [x, 98]], 0xf6ecd4);
        }
    }

    paintDonkeyMonkey(pen) {
        const brown = 0x7a4e2c;
        const darkBrown = 0x4d2f1a;
        const tan = 0xd0a577;
        const muzzle = 0xe0d6c8;
        this.limb(pen, [-30, 78, -78, 74, -94, 34, -72, 12, -62, 30], 7, 4, brown);
        this.limb(pen, [-36, 10, -72, 40, -58, 76], 17, 13, brown);
        this.oval(pen, -26, 92, 54, 28, darkBrown);
        this.oval(pen, 30, 92, 54, 28, darkBrown);
        this.oval(pen, 0, 38, 104, 112, brown);
        this.oval(pen, 12, 44, 60, 78, tan);
        this.line(pen, [-10, 28, 12, 38, 34, 28], 2, brown);
        this.shape(pen, [[-22, -62], [-48, -96], [-44, -112], [-26, -108], [0, -74]], brown);
        this.shape(pen, [[-20, -70], [-39, -98], [-28, -100], [-8, -76]], 0xe0a0a0);
        this.shape(pen, [[14, -76], [18, -110], [30, -116], [42, -104], [36, -70]], brown);
        this.shape(pen, [[20, -78], [24, -104], [34, -102], [31, -76]], 0xe0a0a0);
        this.oval(pen, 6, -48, 78, 68, brown);
        this.shape(pen, [[-12, -78], [-4, -100], [4, -82], [12, -100], [18, -78]], darkBrown);
        this.oval(pen, 20, -52, 50, 44, tan);
        this.oval(pen, 42, -32, 60, 40, muzzle);
        pen.fillStyle(this.outline).fillEllipse(54, -42, 6, 9).fillEllipse(65, -38, 5, 8);
        this.line(pen, [22, -26, 44, -18, 66, -24], 3, this.outline);
        this.shape(pen, [[36, -20], [46, -19], [46, -8], [36, -9]], 0xffffff);
        this.shape(pen, [[46, -19], [56, -20], [55, -9], [46, -8]], 0xffffff);
        this.eye(pen, 10, -60, 8);
        this.eye(pen, 32, -62, 8);
        this.line(pen, [0, -74, 10, -73, 18, -68], 4, this.outline);
        this.line(pen, [25, -71, 34, -75, 42, -74], 4, this.outline);
        this.limb(pen, [34, 12, 66, 34, 78, 4], 17, 13, brown);
        this.oval(pen, 79, -8, 32, 30, darkBrown);
    }
}
