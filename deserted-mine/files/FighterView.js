class FighterView {
    constructor(scene, fighter, handlers) {
        this.scene = scene;
        this.fighter = fighter;
        this.shownHp = fighter.hp;
        this.lastingTint = null;
        this.barWidth = 64;
        this.sizes = { lump: 0.6, goblinG: 0.64, dwarfSg: 0.68, durgin: 0.7, tolek: 0.64, kobold: 0.62,
            imp: 0.6, lemure: 0.72, flameskull: 0.75, ogre: 1.25, risenOgre: 1.15, troll: 1.3, basilisk: 1.25, chimera: 1.6, baron: 1.9 };
        const styles = new TextStyles();
        this.container = scene.add.container(0, 0);
        this.turnRing = scene.add.ellipse(0, -4, 78, 18).setStrokeStyle(2, 0xe8b64c).setVisible(false);
        this.image = scene.add.image(0, 0, fighter.look)
            .setOrigin(0.46, 0.96)
            .setScale(new TextureFactory(scene).scaleFor(this.sizes[fighter.look] ?? 0.8))
            .setFlipX(!fighter.isHero)
            .setInteractive({ useHandCursor: true });
        if (!fighter.isHero) this.image.setOrigin(0.54, 0.96);
        this.name = scene.add.text(0, 11, fighter.name, styles.make(12, styles.pale)).setOrigin(0.5, 0);
        this.barBack = scene.add.rectangle(0, 7, this.barWidth, 6, 0x120c08).setStrokeStyle(1, 0x5a4630);
        this.barFill = scene.add.rectangle(-this.barWidth / 2, 7, this.barWidth, 4, 0x7fb069).setOrigin(0, 0.5);
        this.marker = scene.add.triangle(0, -this.image.displayHeight - 4, 0, 0, 16, 0, 8, 11, 0xf0705a).setVisible(false);
        this.shieldGlow = scene.add.ellipse(0, -this.image.displayHeight / 2, this.image.displayHeight, this.image.displayHeight * 1.15, 0x8fc0ff, 0.12)
            .setStrokeStyle(2, 0x8fc0ff, 0.7).setVisible(false);
        this.container.add([this.turnRing, this.image, this.shieldGlow, this.barBack, this.barFill, this.name, this.marker]);
        this.hasBar = fighter.maxHp > 1;
        this.barBack.setVisible(this.hasBar);
        this.barFill.setVisible(this.hasBar);
        this.image.on('pointerdown', () => handlers.onClick(fighter));
        this.image.on('pointerover', () => handlers.onHover(fighter));
        this.image.on('pointerout', () => handlers.onLeave());
        this.breathing = scene.tweens.add({
            targets: this.image, scaleY: this.image.scaleY * 1.025, duration: Phaser.Math.Between(900, 1400),
            delay: Phaser.Math.Between(0, 800), yoyo: true, repeat: -1, ease: 'Sine.easeInOut'
        });
        scene.tweens.add({ targets: this.marker, y: '-=6', duration: 400, yoyo: true, repeat: -1 });
    }

    faceRight() {
        this.image.setFlipX(false).setOrigin(0.46, 0.96);
    }

    placeAt(x, y) {
        this.container.setPosition(x, y).setDepth(y);
    }

    slideTo(x, y) {
        this.container.setDepth(y);
        this.scene.tweens.add({ targets: this.container, x, y, duration: 180 });
    }

    centerY() {
        return this.container.y - this.image.displayHeight / 2;
    }

    setTargeted(isTargeted, color = 0xf0705a) {
        this.marker.setFillStyle(color).setVisible(isTargeted);
    }

    setActive(isActive) {
        this.turnRing.setVisible(isActive);
    }

    setInvisible(isInvisible) {
        this.image.setAlpha(isInvisible ? 0.3 : 1);
    }

    showHp(hp) {
        this.shownHp = hp;
        const share = hp / this.fighter.maxHp;
        this.barFill.setScale(share, 1).setFillStyle(share > 0.5 ? 0x7fb069 : share > 0.25 ? 0xe0a83c : 0xd0503c);
    }

    flash(color) {
        this.image.setTintFill(color);
        this.scene.time.delayedCall(90, () => this.applyLastingTint());
    }

    applyLastingTint() {
        if (this.lastingTint === null) this.image.clearTint();
        else this.image.setTint(this.lastingTint);
    }

    showSpells() {
        if (!this.fighter.isStanding()) return;
        this.shieldGlow.setVisible(this.fighter.shieldBonus > 0);
        const weakenedTint = this.fighter.damageShare < 1 ? 0xb59ac8 : null;
        this.lastingTint = this.fighter.paralyzedTurns > 0 ? 0x7fb4ff : weakenedTint;
        this.applyLastingTint();
    }

    turnToStone() {
        this.breathing.stop();
        this.lastingTint = 0x77777f;
        this.applyLastingTint();
    }

    floatText(text, color) {
        const styles = new TextStyles();
        const label = this.scene.add.text(this.container.x, this.centerY() - 20, text,
            styles.make(24, color, { stroke: '#120c08', strokeThickness: 4 })).setOrigin(0.5).setDepth(900);
        this.scene.tweens.add({ targets: label, y: '-=42', alpha: 0, duration: 1000, onComplete: () => label.destroy() });
    }

    burst(color, count) {
        for (let index = 0; index < count; index++) {
            const spark = this.scene.add.rectangle(this.container.x, this.centerY(), 5, 5, color).setDepth(880);
            const angle = Phaser.Math.FloatBetween(0, Math.PI * 2);
            const reach = Phaser.Math.Between(24, 62);
            this.scene.tweens.add({
                targets: spark, x: spark.x + Math.cos(angle) * reach, y: spark.y + Math.sin(angle) * reach + 24,
                alpha: 0, angle: 180, duration: Phaser.Math.Between(300, 520), ease: 'Quad.easeOut', onComplete: () => spark.destroy()
            });
        }
    }

    lungeTowards(targetView) {
        const direction = Math.sign(targetView.container.x - this.container.x);
        this.scene.tweens.add({ targets: this.container, x: `+=${direction * 46}`, duration: 110, yoyo: true });
    }

    swingAround(direction, windUp, swing) {
        this.scene.tweens.add({ targets: this.image, angle: -direction * 18, duration: windUp, ease: 'Quad.easeOut' });
        this.scene.tweens.add({ targets: this.image, angle: direction * 24, duration: swing, delay: windUp, ease: 'Quad.easeIn' });
        this.scene.tweens.add({ targets: this.image, angle: 0, duration: 260, delay: windUp + swing, ease: 'Quad.easeOut' });
        this.scene.tweens.add({ targets: this.container, x: `+=${direction * 56}`, duration: swing, delay: windUp, hold: 60, yoyo: true });
    }

    recoil() {
        this.scene.tweens.add({ targets: this.container, x: '-=10', angle: -5, duration: 120, yoyo: true, repeat: 2 });
    }

    die() {
        this.shieldGlow.setVisible(false);
        this.breathing.stop();
        this.setActive(false);
        this.setTargeted(false);
        this.barBack.setVisible(false);
        this.barFill.setVisible(false);
        this.name.setAlpha(0.4);
        this.image.disableInteractive();
        if (this.fighter.isHero) {
            this.scene.tweens.add({ targets: this.image, angle: -90, duration: 350 });
            this.lastingTint = 0x5a5048;
        } else {
            this.scene.tweens.add({ targets: this.image, scaleY: this.image.scaleY * 0.15, alpha: 0.45, duration: 300, ease: 'Bounce.easeOut' });
        }
    }
}
