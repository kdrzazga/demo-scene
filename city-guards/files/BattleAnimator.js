class BattleAnimator {
    constructor(scene, views, diceView, turnOrderBar, rollLog) {
        this.scene = scene;
        this.views = views;
        this.diceView = diceView;
        this.turnOrderBar = turnOrderBar;
        this.rollLog = rollLog;
        this.narrator = new BattleNarrator();
        this.styles = new TextStyles();
        this.soundBoard = new SoundBoard(scene);
        this.isHurried = false;
        this.hurriedSpeed = 6;
        this.steelColor = 0xe8e0cc;
        this.magicColor = 0x7dff6a;
        this.projectileColors = { 'Fire Bolt': 0xff8a3c, 'Poison Spray': 0xb4d84a };
        this.weaponSounds = { 'Fire Bolt': 'fire', 'Poison Spray': 'poison', 'Claws': 'claw', 'Bite': 'bite', 'Bites': 'bite' };
        this.deathSounds = { giantRat: 'squeak', ratSwarm: 'squeak', lizard: 'squeak', spider: 'hiss', centipede: 'hiss', giantLizard: 'hiss', youngTroll: 'roar' };
        this.blastColors = {
            smoke: [0x8a9094, 0xb4babd, 0x666c70],
            poison: [0x6f9a34, 0xb4d84a, 0x46661f],
            fire: [0xff5a2a, 0xff8a3c, 0xffd060]
        };
        this.players = {
            initiative: event => this.playInitiative(event),
            turn: event => this.playTurn(event),
            attack: event => this.playAttack(event),
            save: event => this.playSave(event),
            heal: event => this.playHeal(event),
            protection: event => this.playProtection(event),
            status: event => this.playStatus(event),
            hide: event => this.playHide(event),
            hex: event => this.playHex(event),
            fire: event => this.playFire(event),
            blast: event => this.playBlast(event),
            repel: event => this.playRepel(event),
            bribe: event => this.playBribe(event),
            outcome: event => this.playOutcome(event)
        };
    }

    async play(event) {
        await this.players[event.type](event);
    }

    hurry() {
        this.isHurried = true;
    }

    resetPace() {
        this.isHurried = false;
    }

    wait(duration) {
        return new Promise(resolve => this.scene.time.delayedCall(this.paced(duration), resolve));
    }

    paced(duration) {
        return this.isHurried ? duration / this.hurriedSpeed : duration;
    }

    tell(event) {
        this.rollLog.add(this.narrator.tell(event));
    }

    async playInitiative(event) {
        this.turnOrderBar.show(event.entries.map(entry => entry.fighter));
        this.tell(event);
        for (const { fighter, total } of event.entries) {
            this.views.get(fighter).floatText(String(total), this.styles.gold);
        }
        await this.wait(1100);
    }

    async playTurn(event) {
        this.turnOrderBar.highlight(event.fighter);
        for (const [fighter, view] of this.views) {
            view.setActive(fighter === event.fighter);
            view.showEffects();
        }
        await this.wait(200);
    }

    async playOutcome(event) {
        this.soundBoard.play(event.outcome);
        await this.wait(400);
    }

    async playAttack(event) {
        await this.rollDice({
            title: `${event.attacker.name}: ${event.weapon.name}`,
            rolls: event.rolls, natural: event.natural, verdict: this.narrator.attackRoll(event), isGood: event.isHit
        });
        await this.showStrike(event);
        await this.showImpact(event, event.isHit ? String(event.damage) : this.escapeOf(event, 'miss'));
    }

    async playSave(event) {
        await this.rollCheck(`${event.target.name} against ${event.weapon.name}`, event.check);
        await this.showStrike(event);
        await this.showImpact(event, event.isHit ? String(event.damage) : this.escapeOf(event, 'saved'));
    }

    async rollCheck(title, check) {
        await this.rollDice({
            title, rolls: check.rolls, natural: check.natural, verdict: this.narrator.checkRoll(check), isGood: check.isSuccess
        });
    }

    async rollDice(throwDetails) {
        this.soundBoard.play('dice');
        await this.diceView.show(throwDetails, duration => this.wait(duration));
        await this.wait(450);
    }

    async showStrike(event) {
        const attackerView = this.views.get(event.attacker);
        const targetView = this.views.get(event.target);
        attackerView.setHidden(false);
        this.soundBoard.play(this.soundOf(event.weapon));
        if (event.weapon.isRanged) {
            await this.flyProjectile(attackerView, targetView, this.colorOf(event.weapon));
        } else {
            attackerView.lungeTowards(targetView);
            await this.wait(120);
        }
    }

    soundOf(weapon) {
        if (weapon.name in this.weaponSounds) return this.weaponSounds[weapon.name];
        if (weapon.isMagic) return 'magic';
        return weapon.isRanged ? 'arrow' : 'swing';
    }

    colorOf(weapon) {
        return this.projectileColors[weapon.name] ?? (weapon.isMagic ? this.magicColor : this.steelColor);
    }

    async flyProjectile(fromView, toView, color) {
        const startX = fromView.container.x;
        const startY = fromView.centerY();
        const endX = toView.container.x;
        const endY = toView.centerY();
        const projectiles = [1, 0.45, 0.2].map(alpha => this.scene.add.rectangle(startX, startY, 26, 5, color, alpha)
            .setRotation(Phaser.Math.Angle.Between(startX, startY, endX, endY)).setDepth(850));
        this.scene.tweens.add({
            targets: projectiles, x: endX, y: endY, duration: this.paced(230), delay: this.scene.tweens.stagger(this.paced(25)),
            onComplete: () => projectiles.forEach(projectile => projectile.destroy())
        });
        await this.wait(260);
    }

    async showImpact(event, label) {
        this.tell(event);
        this.views.get(event.target).floatText(label, event.isHit ? this.styles.red : this.styles.dim);
        this.soundBoard.play(this.impactSoundOf(event));
        if (event.isWarded) this.views.get(event.target).flashMagicShield();
        if (event.isHit) this.showDamage(event);
        if (event.isHit && !event.weapon.isRanged) this.views.get(event.target).slash(event.isCritical);
        if (event.isCritical) this.scene.cameras.main.shake(180, 0.006);
        await this.wait(650);
    }

    escapeOf(event, usualWord) {
        return event.isWarded ? 'protected' : usualWord;
    }

    impactSoundOf(event) {
        if (event.isWarded) return 'absorb';
        if (!event.isHit) return 'miss';
        return event.isCritical ? 'critical' : 'hit';
    }

    showDamage(hit) {
        const targetView = this.views.get(hit.target);
        targetView.burst(hit.target.isGuard ? 0xb02a22 : 0x8a9a3a, hit.isCritical ? 16 : 7);
        targetView.showHp(hit.hpAfter);
        targetView.flash(0xffffff);
        if (hit.hpAfter > 0) return;
        targetView.die();
        this.soundBoard.play(this.deathSounds[hit.target.key] ?? 'death');
        this.turnOrderBar.markDead(hit.target);
    }

    async playHeal(event) {
        const targetView = this.views.get(event.target);
        this.tell(event);
        this.soundBoard.play('heal');
        targetView.showHp(event.hpAfter);
        targetView.floatText(`+${event.amount}`, this.styles.green);
        await this.wait(700);
    }

    async playProtection(event) {
        const view = this.views.get(event.fighter);
        this.tell(event);
        this.soundBoard.play('repel');
        view.flashMagicShield();
        view.showEffects();
        view.floatText('invincible', this.styles.gold);
        await this.wait(800);
    }

    async playStatus(event) {
        this.tell(event);
        this.views.get(event.fighter).floatText(event.text, this.styles.pale);
        await this.wait(600);
    }

    async playBribe(event) {
        const view = this.views.get(event.fighter);
        this.tell(event);
        this.soundBoard.play('coin');
        view.floatText(`${event.silver} silver`, this.styles.gold);
        await this.wait(500);
        view.runAway();
        await this.wait(700);
    }

    async playHide(event) {
        const view = this.views.get(event.fighter);
        this.tell(event);
        view.setHidden(event.check.isSuccess);
        view.floatText(event.check.isSuccess ? 'hides' : 'fails to hide', this.styles.pale);
        await this.wait(450);
    }

    async playHex(event) {
        const targetView = this.views.get(event.target);
        this.soundBoard.play('curse');
        await this.flyProjectile(this.views.get(event.attacker), targetView, this.magicColor);
        await this.rollCheck(`${event.target.name} against Weakening Hex`, event.check);
        this.tell(event);
        targetView.applyTint();
        targetView.floatText(event.check.isSuccess ? 'resists' : 'hexed', event.check.isSuccess ? this.styles.pale : this.styles.red);
        await this.wait(650);
    }

    async playFire(event) {
        const attackerView = this.views.get(event.attacker);
        this.tell(event);
        this.soundBoard.play('fire');
        this.scene.cameras.main.shake(300, 0.004);
        await Promise.all(event.hits.map(hit => this.flyFire(attackerView, this.views.get(hit.target))));
        for (const hit of event.hits) {
            this.rollLog.add(this.narrator.tellFireHit(hit));
            this.showFireHit(hit);
        }
        await this.wait(900);
    }

    showFireHit(hit) {
        const view = this.views.get(hit.target);
        if (hit.isWarded) {
            view.flashMagicShield();
            view.floatText('protected', this.styles.gold);
            return;
        }
        view.floatText(String(hit.damage), this.styles.red);
        this.showDamage(hit);
    }

    async flyFire(fromView, toView) {
        const flames = [0x2f8a3a, 0x7dff6a, 0xeaffc0].map((color, index) =>
            this.scene.add.circle(fromView.container.x, fromView.centerY(), 20 - index * 6, color, 0.8).setDepth(850));
        this.scene.tweens.add({
            targets: flames, x: toView.container.x, y: toView.centerY(), scale: 1.8,
            duration: this.paced(420), delay: this.scene.tweens.stagger(this.paced(60)),
            onComplete: () => flames.forEach(flame => flame.destroy())
        });
        await this.wait(560);
    }

    async playBlast(event) {
        const targetViews = event.hits.map(hit => this.views.get(hit.target));
        const middleOf = values => values.reduce((sum, value) => sum + value, 0) / values.length;
        const x = middleOf(targetViews.map(view => view.container.x));
        const y = middleOf(targetViews.map(view => view.centerY()));
        this.tell(event);
        await this.lobTowards(this.views.get(event.attacker), x, y, this.blastColors[event.effect][1]);
        this.spreadCloud(targetViews, this.blastColors[event.effect]);
        this.soundBoard.play(event.effect === 'fire' ? 'explosion' : 'smoke');
        if (event.effect === 'fire') this.scene.cameras.main.shake(350, 0.007);
        for (const hit of event.hits) this.showBlastHit(event, hit);
        await this.wait(1000);
    }

    async lobTowards(attackerView, x, y, color) {
        const startX = attackerView.container.x;
        const startY = attackerView.centerY();
        const missile = this.scene.add.circle(startX, startY, 8, color).setStrokeStyle(2, 0x120c08).setDepth(860);
        const flight = { progress: 0 };
        this.scene.tweens.add({
            targets: flight, progress: 1, duration: this.paced(420),
            onUpdate: () => missile.setPosition(
                Phaser.Math.Linear(startX, x, flight.progress),
                Phaser.Math.Linear(startY, y, flight.progress) - Math.sin(flight.progress * Math.PI) * 90),
            onComplete: () => missile.destroy()
        });
        await this.wait(440);
    }

    spreadCloud(targetViews, colors) {
        for (const view of targetViews) {
            for (let puff = 0; puff < 7; puff++) {
                const cloud = this.scene.add.circle(view.container.x, view.centerY(), Phaser.Math.Between(14, 26), colors[puff % colors.length], 0.7).setDepth(845);
                this.scene.tweens.add({
                    targets: cloud, x: `+=${Phaser.Math.Between(-55, 55)}`, y: `+=${Phaser.Math.Between(-45, 25)}`, scale: 2.2, alpha: 0,
                    duration: Phaser.Math.Between(700, 1300), ease: 'Quad.easeOut', onComplete: () => cloud.destroy()
                });
            }
        }
    }

    showBlastHit(event, hit) {
        const view = this.views.get(hit.target);
        this.rollLog.add(this.narrator.tellBlastHit(event, hit));
        view.floatText(hit.check ? String(hit.damage) : 'in smoke', hit.check ? this.styles.red : this.styles.pale);
        if (hit.check) this.showDamage(hit);
        else view.applyTint();
    }

    async playRepel(event) {
        const casterView = this.views.get(event.attacker);
        const targetView = this.views.get(event.target);
        this.soundBoard.play('magic');
        await this.flyProjectile(casterView, targetView, this.magicColor);
        targetView.flashMagicShield();
        targetView.floatText('repelled', this.styles.blue);
        this.soundBoard.play('repel');
        this.tell(event);
        if (event.rebound) await this.showRebound(targetView, casterView, event.rebound);
        targetView.showEffects();
        await this.wait(700);
    }

    async showRebound(guardView, casterView, rebound) {
        await this.wait(200);
        await this.flyProjectile(guardView, casterView, this.magicColor);
        casterView.floatText(rebound.damage > 0 ? String(rebound.damage) : 'hexed', this.styles.gold);
        if (rebound.damage > 0) this.showDamage(rebound);
        else casterView.applyTint();
    }
}
