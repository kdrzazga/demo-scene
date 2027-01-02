class MapView {
    constructor(scene, cityMap, callbacks) {
        this.scene = scene;
        this.cityMap = cityMap;
        this.callbacks = callbacks;
        this.width = 980;
        this.height = 720;
        this.ink = 0x2c1a10;
        this.inkText = '#2c1a10';
        this.paper = '#ecdcb0';
        this.labelOffsets = {
            top: { x: 0, y: -18, originX: 0.5 },
            bottom: { x: 0, y: 18, originX: 0.5 },
            left: { x: -13, y: 0, originX: 1 },
            right: { x: 13, y: 0, originX: 0 }
        };
        this.paintMap();
        this.paintRoads();
        this.paintRailways();
        this.paintSeaRoutes();
        this.rumourRings = scene.add.graphics();
        this.moveRings = scene.add.graphics();
        this.plotRing = scene.add.graphics();
        this.markers = [];
        cityMap.cities.forEach(city => this.addCity(city));
        scene.tweens.add({ targets: this.moveRings, alpha: 0.35, duration: 650, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
    }

    paintMap() {
        this.scene.add.image(this.width / 2, this.height / 2, this.cityMap.textureKey).setDisplaySize(this.width, this.height);
        this.darkness = this.scene.add.rectangle(this.width / 2, this.height / 2, this.width, this.height, 0x0b1440, 0.42);
        const styles = new TextStyles();
        for (const sea of this.cityMap.seaNames) {
            this.scene.add.text(sea.x, sea.y, sea.text, { ...styles.make(sea.size, '#33515a'), fontStyle: 'italic' }).setOrigin(0.5);
        }
    }

    paintRoads() {
        const roads = this.scene.add.graphics();
        for (const [width, color, alpha] of [[5, 0xecdcb0, 0.55], [2.5, 0x6b4423, 1]]) {
            roads.lineStyle(width, color, alpha);
            for (const [from, to] of this.cityMap.roads) {
                this.curveBetween(from, to, this.cityMap.roadBends).draw(roads, 40);
            }
        }
    }

    curveBetween(from, to, bends) {
        const start = new Phaser.Math.Vector2(this.cityMap.find(from));
        const end = new Phaser.Math.Vector2(this.cityMap.find(to));
        const bend = bends[`${from}-${to}`] ?? 0;
        const direction = end.clone().subtract(start).normalize();
        const middle = start.clone().add(end).scale(0.5);
        middle.x -= direction.y * bend;
        middle.y += direction.x * bend;
        return new Phaser.Curves.QuadraticBezier(start, middle, end);
    }

    paintRailways() {
        const railways = this.scene.add.graphics();
        for (const [from, to] of this.cityMap.railways) {
            const curve = this.curveBetween(from, to, this.cityMap.railwayBends);
            railways.lineStyle(2, this.ink, 0.85);
            curve.draw(railways, 40);
            const tieCount = Math.round(curve.getLength() / 9);
            for (let tie = 1; tie < tieCount; tie += 1) {
                const point = curve.getPointAt(tie / tieCount);
                const direction = curve.getTangentAt(tie / tieCount);
                railways.lineBetween(point.x - direction.y * 4, point.y + direction.x * 4, point.x + direction.y * 4, point.y - direction.x * 4);
            }
        }
    }

    paintSeaRoutes() {
        const routes = this.scene.add.graphics();
        for (const [from, to] of this.cityMap.seaRoutes) {
            const curve = this.curveBetween(from, to, this.cityMap.seaBends);
            const dashCount = Math.round(curve.getLength() / 13);
            routes.lineStyle(2.5, 0xf3e6c0, 0.9);
            for (let dash = 0; dash < dashCount; dash += 1) {
                const start = curve.getPointAt((dash + 0.2) / dashCount);
                const end = curve.getPointAt((dash + 0.75) / dashCount);
                routes.lineBetween(start.x, start.y, end.x, end.y);
            }
        }
    }

    addCity(city) {
        const region = this.cityMap.regions[city.region];
        this.scene.add.circle(city.x, city.y, 8, region.color).setStrokeStyle(2.5, this.ink);
        this.scene.add.circle(city.x, city.y, 2.5, 0xecdcb0);
        const offset = this.labelOffsets[city.label];
        const style = { ...new TextStyles().make(14, this.inkText), fontStyle: 'bold', stroke: this.paper, strokeThickness: 4 };
        this.scene.add.text(city.x + offset.x, city.y + offset.y, city.name, style).setOrigin(offset.originX, 0.5);
        const zone = this.scene.add.zone(city.x, city.y, 36, 36).setInteractive({ useHandCursor: true });
        zone.on('pointerdown', () => this.callbacks.onCity(city.key));
        zone.on('pointerover', () => this.callbacks.onHover(city.key));
        zone.on('pointerout', () => this.callbacks.onHover(null));
    }

    ring(graphics, cityKey, radius, width, color) {
        const city = this.cityMap.find(cityKey);
        graphics.lineStyle(width, color, 1);
        graphics.strokeCircle(city.x, city.y, radius);
    }

    showMoves(cityKeys) {
        this.moveRings.clear();
        cityKeys.forEach(key => this.ring(this.moveRings, key, 15, 4, 0xfff2a8));
    }

    showState(hunt) {
        this.darkness.setVisible(hunt.isNight());
        this.rumourRings.clear();
        if (hunt.rumour) {
            this.cityMap.cities.filter(city => city.region === hunt.rumour).forEach(city => this.ring(this.rumourRings, city.key, 11, 3, 0xd8202c));
        }
        if (hunt.heading && hunt.turn - hunt.heading.turn <= hunt.trailMemory) {
            this.showHeading(hunt.heading);
        }
        this.plotRing.clear();
        if (hunt.plot) {
            this.ring(this.plotRing, hunt.plot.city, 21, 5, 0xb04be0);
        }
        this.markers.forEach(marker => marker.destroy());
        this.markers = [];
        Object.keys(hunt.visibleVictims()).forEach(key => this.markVictim(this.cityMap.find(key)));
        hunt.garlicCities().forEach(key => this.markGarlic(this.cityMap.find(key), key in hunt.visibleVictims()));
        hunt.visibleGuards().forEach(key => this.markGuard(this.cityMap.find(key)));
        for (const [key, turn] of Object.entries(hunt.sightings)) {
            if (hunt.turn - turn <= hunt.trailMemory) {
                this.markSighting(this.cityMap.find(key), hunt.turn - turn);
            }
        }
    }

    markVictim(city) {
        this.markers.push(this.scene.add.image(city.x - 15, city.y + 13, 'teeth').setDisplaySize(24, 24));
    }

    showHeading({ from, to }) {
        this.ring(this.rumourRings, to, 11, 3, 0xd8202c);
        if (from === to) {
            return;
        }
        const start = new Phaser.Math.Vector2(this.cityMap.find(from));
        const end = new Phaser.Math.Vector2(this.cityMap.find(to));
        const direction = end.clone().subtract(start).normalize();
        const side = new Phaser.Math.Vector2(-direction.y, direction.x);
        const tail = start.clone().add(direction.clone().scale(12));
        const tip = end.clone().subtract(direction.clone().scale(14));
        const neck = tip.clone().subtract(direction.clone().scale(13));
        this.rumourRings.lineStyle(5, 0xd8202c, 1).lineBetween(tail.x, tail.y, neck.x, neck.y);
        this.rumourRings.fillStyle(0xd8202c, 1).fillTriangle(tip.x, tip.y, neck.x + side.x * 9, neck.y + side.y * 9, neck.x - side.x * 9, neck.y - side.y * 9);
    }

    markGarlic(city, isNextToFangs) {
        const garlic = this.scene.add.graphics({ x: city.x - (isNextToFangs ? 40 : 15), y: city.y + 13 });
        garlic.fillStyle(0x2f5a2c, 1).fillCircle(0, 0, 12).lineStyle(1.5, 0xecdcb0, 1).strokeCircle(0, 0, 12);
        garlic.fillStyle(0xf6efdc, 1).fillTriangle(-3, -2, 3, -2, 0, -10);
        garlic.fillEllipse(-4, 2, 8, 11).fillEllipse(4, 2, 8, 11).fillEllipse(0, 2, 7, 13);
        garlic.lineStyle(1, 0xa884a8, 1).lineBetween(-2, -3, -3, 7).lineBetween(2, -3, 3, 7);
        this.markers.push(garlic);
    }

    markGuard(city) {
        this.markers.push(this.scene.add.image(city.x - 15, city.y + 35, 'zombie').setDisplaySize(26, 26));
    }

    markSighting(city, age) {
        const style = { ...new TextStyles().make(13, '#ffffff'), fontStyle: 'bold' };
        this.markers.push(this.scene.add.circle(city.x + 15, city.y + 13, 9, 0x7a1020).setStrokeStyle(1.5, 0xecdcb0));
        this.markers.push(this.scene.add.text(city.x + 15, city.y + 13, `${age}`, style).setOrigin(0.5));
    }
}
