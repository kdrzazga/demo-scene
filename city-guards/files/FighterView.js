class FighterView {
    constructor(scene, fighter, handlers) {
        this.scene = scene;
        this.fighter = fighter;
        this.shownHp = fighter.hp;
        this.barWidth = 64;
        this.sizes = { goblin: 0.72, shaman: 0.74, giantRat: 0.78, ratSwarm: 0.95, spider: 0.6, lizard: 0.5, giantLizard: 0.95, centipede: 0.75,
            kobold: 0.72, koboldScarred: 0.72, banditLeader: 1, youngTroll: 1.25 };
        this.hexTint = 0xa8d890;
        this.smokeTint = 0x8a9298;
        const styles = new TextStyles();
        this.container = scene.add.container(0, 0);
        this.turnRing = scene.add.ellipse(0, -4, 78, 18).setStrokeStyle(2, 0xe8b64c).setVisible(false);
        this.image = scene.add.image(0, 0, fighter.look)
            .setOrigin(fighter.isGuard ? 0.46 : 0.54, 0.96)
            .setScale(new TextureFactory(scene).scaleFor(this.sizes[fighter.look] ?? 0.92))
            .setFlipX(!fighter.isGuard)
            .setInteractive({ useHandCursor: true });
        const height = this.image.displayHeight;
        this.name = scene.add.text(0, 11, fighter.name, styles.make(12, styles.pale)).setOrigin(0.5, 0);
        this.barBack = scene.add.rectangle(0, 7, this.barWidth, 6, 0x120c08).setStrokeStyle(1, 0x5a4630);
        this.barFill = scene.add.rectangle(-this.barWidth / 2, 7, this.barWidth, 4, 0x7fb069).setOrigin(0, 0.5);
        this.marker = scene.add.triangle(0, -height - 4, 0, 0, 16, 0, 8, 11, 0xf0705a).setVisible(false);
        this.amuletGem = scene.add.star(0, -height * 0.52, 4, 3, 7, 0x8fd0ff).setStrokeStyle(1, 0xffffff).setVisible(false);
        this.magicShield = scene.add.ellipse(0, -height / 2, height * 0.95, height * 1.15, 0x8fd0ff, 0.25)
            .setStrokeStyle(3, 0xd8f0ff).setAlpha(0);
        this.aura = scene.add.ellipse(0, -height / 2, height * 0.85, height * 1.1, 0xffd860, 0.16)
            .setStrokeStyle(2, 0xffe9a0, 0.9).setVisible(false);
        scene.tweens.add({ targets: this.aura, scale: 1.08, duration: 620, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
        this.container.add([this.turnRing, this.image, this.aura, this.amuletGem, this.magicShield, this.barBack, this.barFill, this.name, this.marker]);
        this.image.on('pointerdown', () => handlers.onClick(fighter));
        this.image.on('pointerover', () => handlers.onHover(fighter));
        this.image.on('pointerout', () => handlers.onLeave());
        this.breathing = scene.tweens.add({
            targets: this.image, scaleY: this.image.scaleY * 1.025, duration: Phaser.Math.Between(900, 1400),
            delay: Phaser.Math.Between(0, 800), yoyo: true, repeat: -1, ease: 'Sine.easeInOut'
        });
        scene.tweens.add({ targets: this.marker, y: '-=6', duration: 400, yoyo: true, repeat: -1 });
        this.showHp(fighter.hp);
        this.showEffects();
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

    showEffects() {
        this.setHidden(this.fighter.isHidden);
        this.aura.setVisible(this.fighter.isAlive() && this.fighter.isInvincible());
        this.amuletGem.setVisible(this.fighter.isAlive() && this.fighter.canRepelMagic());
        this.applyTint();
    }

    setHidden(isHidden) {
        this.image.setAlpha(isHidden ? 0.4 : 1);
    }

    applyTint() {
        if (this.fighter.isAlive() && this.fighter.hexedTurns + this.fighter.poisonedTurns > 0) this.image.setTint(this.hexTint);
        else if (this.fighter.isAlive() && this.fighter.smokedTurns > 0) this.image.setTint(this.smokeTint);
        else if (this.shownHp > 0) this.image.clearTint();
        else this.image.setTint(0x5a5048);
    }

    showHp(hp) {
        this.shownHp = hp;
        const share = hp / this.fighter.maxHp;
        this.barFill.setScale(share, 1).setFillStyle(share > 0.5 ? 0x7fb069 : share > 0.25 ? 0xe0a83c : 0xd0503c);
    }

    flash(color) {
        this.image.setTintFill(color);
        this.scene.time.delayedCall(90, () => this.applyTint());
    }

    flashMagicShield() {
        this.magicShield.setAlpha(1).setScale(0.7);
        this.scene.tweens.add({ targets: this.magicShield, alpha: 0, scale: 1.25, duration: 700, ease: 'Quad.easeOut' });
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

    slash(isCritical) {
        const cut = this.scene.add.graphics({ x: this.container.x, y: this.centerY() }).setDepth(870).setAngle(Phaser.Math.Between(-35, 35));
        cut.lineStyle(isCritical ? 9 : 5, 0xfff8e8, 0.9).beginPath().arc(0, 0, isCritical ? 46 : 32, -2.4, -0.3).strokePath();
        this.scene.tweens.add({ targets: cut, alpha: 0, scale: 1.35, angle: '+=40', duration: 230, onComplete: () => cut.destroy() });
    }

    spillBlood() {
        const pool = this.scene.add.ellipse(0, 0, 74, 15, this.fighter.isGuard ? 0x6a1814 : 0x3f4a1c, 0.75).setScale(0);
        this.container.addAt(pool, 0);
        this.scene.tweens.add({ targets: pool, scale: 1, delay: 250, duration: 900, ease: 'Quad.easeOut' });
    }

    lungeTowards(targetView) {
        const direction = Math.sign(targetView.container.x - this.container.x);
        this.scene.tweens.add({ targets: this.container, x: `+=${direction * 46}`, duration: 110, yoyo: true });
    }

    runAway() {
        this.image.setFlipX(this.fighter.isGuard);
        this.scene.tweens.add({ targets: this.container, x: 1400, duration: 650, ease: 'Quad.easeIn' });
    }

    die() {
        this.breathing.stop();
        this.setActive(false);
        this.setTargeted(false);
        this.setHidden(false);
        this.amuletGem.setVisible(false);
        this.barBack.setVisible(false);
        this.barFill.setVisible(false);
        this.name.setAlpha(0.4);
        this.image.disableInteractive();
        this.spillBlood();
        this.scene.tweens.add({ targets: this.image, angle: this.fighter.isGuard ? -90 : 90, duration: 350 });
    }
}
