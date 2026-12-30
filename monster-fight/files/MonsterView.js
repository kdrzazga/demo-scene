class MonsterView {
    constructor(scene, x, y, monsterName, facing) {
        this.scene = scene;
        this.monsterName = monsterName;
        this.home = { x, y };
        this.facing = facing;
        this.flightTime = 450;
        this.missiles = { 'Donkey Monkey': '🍌', 'Basilisk': '👁️', 'Golden Duck': '🥚', 'Bat Cat': '🦇', 'Mole Troll': '🪨' };
        this.figure = new MonsterPainter(scene).paint(monsterName).setScale(facing, 1);
        this.body = scene.add.container(x, y, [this.figure]).setDepth(1);
        this.breathing = scene.tweens.add({ targets: this.figure, scaleY: 1.03, duration: 1300, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
    }

    destroy() {
        this.scene.tweens.killTweensOf([this.figure, this.body]);
        this.body.destroy();
    }

    attack(target) {
        this.scene.tweens.add({ targets: this.body, x: this.home.x + this.facing * 40, duration: 150, yoyo: true, ease: 'Quad.easeOut' });
        if (this.monsterName === 'Wawel Dragon') {
            this.breatheFire(target);
        } else {
            this.throwMissile(target);
        }
    }

    breatheFire(target) {
        const colours = [0xffe27a, 0xff9a2e, 0xe0451f];
        for (let index = 0; index < 18; index++) {
            const flame = this.scene.add.circle(this.home.x + this.facing * 90, this.home.y - 74, 8, colours[index % colours.length]).setDepth(5);
            this.scene.tweens.add({
                targets: flame, delay: index * 18, duration: this.flightTime,
                x: target.home.x, y: target.home.y + Phaser.Math.Between(-60, 60),
                scale: Phaser.Math.FloatBetween(2, 4), alpha: 0.2,
                onComplete: () => flame.destroy()
            });
        }
    }

    throwMissile(target) {
        const missile = this.scene.add.text(this.home.x + this.facing * 80, this.home.y - 20, this.missiles[this.monsterName], { fontSize: '48px', padding: { top: 6, bottom: 6 } })
            .setOrigin(0.5).setDepth(5);
        this.scene.tweens.add({
            targets: missile, x: target.home.x, y: target.home.y, angle: this.facing * 900, duration: this.flightTime,
            onComplete: () => missile.destroy()
        });
    }

    shake() {
        this.scene.tweens.add({ targets: this.body, x: this.home.x - this.facing * 14, alpha: 0.4, duration: 60, yoyo: true, repeat: 3 });
    }

    showChange(content, colour, row = 0) {
        const label = this.scene.add.text(this.home.x, this.home.y - 30 + row * 40, content, {
            fontFamily: 'Verdana, "Segoe UI Emoji"', fontSize: '30px', fontStyle: 'bold', color: colour,
            stroke: '#14100c', strokeThickness: 6, padding: { top: 4, bottom: 4 }
        }).setOrigin(0.5).setDepth(6);
        this.scene.tweens.add({ targets: label, y: label.y - 70, alpha: 0, duration: 1500, ease: 'Quad.easeIn', onComplete: () => label.destroy() });
    }

    celebrate() {
        if (this.body.active) {
            this.scene.tweens.add({ targets: this.body, y: this.home.y - 30, duration: 260, yoyo: true, repeat: -1, ease: 'Quad.easeOut' });
        }
    }

    fall() {
        if (this.body.active) {
            this.breathing.stop();
            this.scene.tweens.add({ targets: this.body, angle: -this.facing * 90, y: this.home.y + 40, alpha: 0.5, duration: 700, ease: 'Bounce.easeOut' });
        }
    }
}
