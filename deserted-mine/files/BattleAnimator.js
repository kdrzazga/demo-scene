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
        this.magicWeapons = ['Sacred Flame', 'Dark Flame'];
        this.isHurried = false;
        this.hurriedSpeed = 6;
        this.projectileColors = { 'Sacred Flame': 0xffe08a, 'Dark Flame': 0xb070ff, 'Fire Ray': 0xff8a3c, Scroll: 0xc8a0ff };
        this.players = {
            initiative: event => this.playInitiative(event),
            turn: event => this.playTurn(event),
            rings: event => this.playRings(event),
            attack: event => this.playAttack(event),
            save: event => this.playSave(event),
            heal: event => this.playHeal(event),
            status: event => this.playStatus(event),
            poison: event => this.playPoison(event),
            light: event => this.playLight(event),
            gaze: event => this.playGaze(event),
            breath: event => this.playBreath(event),
            whirlwind: event => this.playWhirlwind(event),
            collapse: event => this.playCollapse(event),
            bomb: event => this.playBomb(event),
            assassinate: event => this.playAssassinate(event),
            stalactite: event => this.playStalactite(event),
            spell: event => this.playSpell(event),
            fade: event => this.playFade(event),
            outcome: event => this.playOutcome(event)
        };
    }

    async play(event) {
        await this.players[event.type](event);
    }

    async playOutcome(event) {
        this.soundBoard.play(event.outcome);
        await this.wait(400);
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

    async playRings(event) {
        this.tell(event);
        for (const { hero, check } of event.entries) {
            this.views.get(hero).floatText(String(check.total), check.isSuccess ? this.styles.gold : this.styles.dim);
        }
        await this.wait(1600);
    }

    async playTurn(event) {
        this.turnOrderBar.arrange(event.order);
        this.turnOrderBar.highlight(event.fighter);
        for (const [fighter, view] of this.views) {
            view.setActive(fighter === event.fighter);
            view.showSpells();
        }
        await this.wait(200);
    }

    async playAttack(event) {
        await this.showDice(event, this.narrator.attackRoll(event), event.isHit);
        await this.showStrike(event);
        await this.showImpact(event, event.isHit ? this.damageLabel(event) : 'miss');
    }

    async playSave(event) {
        await this.showDice(event, this.narrator.saveRoll(event), event.isHit);
        await this.showStrike(event);
        await this.showImpact(event, event.isHit ? this.damageLabel(event) : 'saved');
    }

    async showDice(event, verdict, isGood) {
        const title = `${event.attacker.name}: ${event.weapon.name}`;
        await this.rollDice({ title, rolls: event.rolls, natural: event.natural, verdict, isGood });
    }

    async rollDice(throwDetails) {
        this.soundBoard.play('dice');
        await this.diceView.show(throwDetails, duration => this.wait(duration));
        await this.wait(450);
    }

    damageLabel(event) {
        return event.isAbsorbed ? 'absorbed' : String(event.damage);
    }

    async showStrike(event) {
        const attackerView = this.views.get(event.attacker);
        attackerView.setInvisible(event.attacker.isInvisible);
        this.soundBoard.play(this.soundOf(event.weapon));
        if (event.weapon.isRanged) {
            await this.flyProjectile(attackerView, this.views.get(event.target), event.weapon);
        } else {
            attackerView.lungeTowards(this.views.get(event.target));
            await this.wait(120);
        }
    }

    soundOf(weapon) {
        if (weapon.name === 'Fire Ray') return 'fire';
        if (this.magicWeapons.includes(weapon.name)) return 'magic';
        return weapon.isRanged ? 'arrow' : 'swing';
    }

    async flyProjectile(attackerView, targetView, weapon) {
        const startX = attackerView.container.x;
        const startY = attackerView.centerY();
        const endX = targetView.container.x;
        const endY = targetView.centerY();
        const projectile = this.scene.add.rectangle(startX, startY, 26, 4, this.projectileColors[weapon.name] ?? 0xe8e0cc)
            .setRotation(Phaser.Math.Angle.Between(startX, startY, endX, endY)).setDepth(850);
        const duration = this.paced(240);
        this.scene.tweens.add({ targets: projectile, x: endX, y: endY, duration, onComplete: () => projectile.destroy() });
        await this.wait(240);
    }

    async showImpact(event, label) {
        const targetView = this.views.get(event.target);
        this.tell(event);
        targetView.floatText(label, event.isHit ? this.styles.red : this.styles.dim);
        this.soundBoard.play(this.impactSoundOf(event));
        if (event.isHit) this.showDamage(event);
        if (event.isCritical) this.scene.cameras.main.shake(180, 0.006);
        await this.wait(650);
    }

    impactSoundOf(event) {
        if (!event.isHit) return 'miss';
        if (event.isAbsorbed) return 'absorb';
        return event.isCritical ? 'critical' : 'hit';
    }

    showDamage(event) {
        const targetView = this.views.get(event.target);
        if (!event.isAbsorbed) targetView.burst(event.target.isHero ? 0xb02a22 : 0xe0d0a8, event.isCritical ? 16 : 7);
        targetView.flash(event.isAbsorbed ? 0xd0342c : 0xffffff);
        targetView.showHp(event.hpAfter);
        if (event.hpAfter > 0) return;
        targetView.die();
        this.soundBoard.play('death');
        this.turnOrderBar?.markDead(event.target);
    }

    async playHeal(event) {
        const targetView = this.views.get(event.target);
        this.tell(event);
        this.soundBoard.play('heal');
        targetView.showHp(event.hpAfter);
        targetView.floatText(`+${event.amount}`, this.styles.green);
        await this.wait(700);
    }

    async playStatus(event) {
        const view = this.views.get(event.fighter);
        this.tell(event);
        view.setInvisible(event.fighter.isInvisible);
        view.floatText(event.text, this.styles.pale);
        await this.wait(600);
    }

    async rollEventCheck(event, title) {
        const { rolls, natural, isSuccess } = event.check;
        await this.rollDice({ title, rolls, natural, verdict: this.narrator.checkRoll(event.check), isGood: isSuccess });
        this.tell(event);
    }

    async playLight(event) {
        await this.rollEventCheck(event, `${event.fighter.name}: Produce Flame`);
        if (event.check.isSuccess) {
            this.soundBoard.play('fire');
            this.scene.showLight();
        }
        await this.wait(500);
    }

    async playGaze(event) {
        const targetView = this.views.get(event.target);
        this.soundBoard.play('gaze');
        await this.flyProjectile(this.views.get(event.attacker), targetView, { name: 'Gaze' });
        await this.rollEventCheck(event, `${event.target.name} meets the gaze`);
        if (event.target.isPetrified) targetView.turnToStone();
        targetView.floatText(this.gazeLabel(event), event.check.isSuccess ? this.styles.pale : this.styles.red);
        await this.wait(650);
    }

    gazeLabel(event) {
        if (event.check.isSuccess) return 'resists';
        return event.target.isPetrified ? 'stone!' : 'frozen';
    }

    async playBreath(event) {
        const attackerView = this.views.get(event.attacker);
        this.tell(event);
        attackerView.floatText('Fire!', this.styles.red);
        this.soundBoard.play('fire');
        this.scene.cameras.main.shake(500, 0.005);
        await Promise.all(event.hits.map(hit => this.flyFire(attackerView, this.views.get(hit.target))));
        for (const hit of event.hits) {
            this.rollLog.add(this.narrator.tellBreathHit(hit));
            this.views.get(hit.target).floatText(this.damageLabel(hit), this.styles.red);
            this.showDamage(hit);
        }
        await this.wait(900);
    }

    async flyFire(attackerView, targetView) {
        const flames = [0xff5a2a, 0xff8a3c, 0xffd060].map((color, index) =>
            this.scene.add.circle(attackerView.container.x, attackerView.centerY(), 22 - index * 6, color, 0.8).setDepth(850));
        this.scene.tweens.add({
            targets: flames, x: targetView.container.x, y: targetView.centerY(), scale: 2,
            duration: this.paced(420), delay: this.scene.tweens.stagger(this.paced(60)),
            onComplete: () => flames.forEach(flame => flame.destroy())
        });
        await this.wait(560);
    }

    async playWhirlwind(event) {
        const attackerView = this.views.get(event.attacker);
        const { strikes } = event;
        this.tell(event);
        await this.rollDice({
            title: `${event.attacker.name}: ${event.weapon.name}`,
            rolls: strikes.map(strike => strike.natural),
            countedDice: [...strikes.keys()].filter(index => strikes[index].isHit),
            verdict: this.narrator.whirlwindRoll(event),
            isGood: strikes.some(strike => strike.isHit)
        });
        await this.sweepClub(attackerView, strikes.map(strike => this.views.get(strike.target)));
        strikes.forEach(strike => this.showWhirlwindHit(strike));
        if (strikes.some(strike => strike.isHit)) this.scene.cameras.main.shake(220, 0.007);
        await this.wait(900);
    }

    async sweepClub(attackerView, targetViews) {
        const direction = Math.sign(targetViews[0].container.x - attackerView.container.x);
        attackerView.swingAround(direction, this.paced(220), this.paced(200));
        await this.wait(220);
        this.soundBoard.play('swing');
        this.drawSweep(targetViews, direction, this.paced(200));
        await this.wait(200);
    }

    drawSweep(targetViews, direction, duration) {
        const heights = targetViews.map(view => view.centerY());
        const distances = targetViews.map(view => view.container.x * direction);
        const nearX = Math.min(...distances) * direction;
        const farX = Math.max(...distances) * direction;
        const top = Math.min(...heights) - 70;
        const bottom = Math.max(...heights) + 70;
        const path = new Phaser.Curves.QuadraticBezier(
            new Phaser.Math.Vector2(nearX - direction * 40, top),
            new Phaser.Math.Vector2(farX + direction * 90, (top + bottom) / 2),
            new Phaser.Math.Vector2(nearX - direction * 40, bottom)
        ).getPoints(24);
        const trail = this.scene.add.graphics().setDepth(860);
        this.scene.tweens.addCounter({
            from: 1, to: path.length - 1, duration,
            onUpdate: tween => this.paintTrail(trail, path.slice(0, Math.floor(tween.getValue()) + 1)),
            onComplete: () => this.scene.tweens.add({ targets: trail, alpha: 0, duration: 260, onComplete: () => trail.destroy() })
        });
    }

    paintTrail(trail, points) {
        trail.clear();
        for (let index = 1; index < points.length; index++) {
            const strength = index / points.length;
            trail.lineStyle(4 + strength * 16, 0xf0e2c0, 0.15 + strength * 0.5);
            trail.lineBetween(points[index - 1].x, points[index - 1].y, points[index].x, points[index].y);
        }
    }

    showWhirlwindHit(strike) {
        this.tell(strike);
        this.views.get(strike.target).floatText(strike.isHit ? this.damageLabel(strike) : 'miss', strike.isHit ? this.styles.red : this.styles.dim);
        this.soundBoard.play(this.impactSoundOf(strike));
        if (strike.isHit) this.showDamage(strike);
    }

    async playSpell(event) {
        const targetView = this.views.get(event.target);
        this.tell(event);
        this.soundBoard.play('magic');
        if (event.target !== event.fighter) await this.flyProjectile(this.views.get(event.fighter), targetView, { name: 'Scroll' });
        targetView.showSpells();
        targetView.floatText(event.label, event.target.isHero ? this.styles.green : this.styles.gold);
        await this.wait(700);
    }

    async playFade(event) {
        const targetView = this.views.get(event.target);
        this.tell(event);
        targetView.showSpells();
        targetView.floatText('spell ends', this.styles.dim);
        await this.wait(400);
    }

    async playBomb(event) {
        const targetViews = event.hits.map(hit => this.views.get(hit.target));
        const middleOf = values => values.reduce((sum, value) => sum + value, 0) / values.length;
        const x = middleOf(targetViews.map(view => view.container.x));
        const y = middleOf(targetViews.map(view => view.centerY()));
        this.tell(event);
        await this.lobBomb(this.views.get(event.attacker), x, y);
        this.explodeAt(x, y);
        for (const hit of event.hits) {
            this.rollLog.add(this.narrator.tellBombHit(hit));
            this.views.get(hit.target).floatText(String(hit.damage), hit.damage > 0 ? this.styles.red : this.styles.dim);
            if (hit.damage > 0) this.showDamage(hit);
        }
        await this.wait(900);
    }

    async lobBomb(attackerView, x, y) {
        const bomb = this.scene.add.circle(attackerView.container.x, attackerView.centerY(), 8, 0x1a1a1e)
            .setStrokeStyle(2, 0xffa040).setDepth(870);
        const peak = Math.min(bomb.y, y) - 110;
        this.soundBoard.play('swing');
        this.scene.tweens.add({ targets: bomb, x, duration: this.paced(520) });
        this.scene.tweens.add({ targets: bomb, y: peak, duration: this.paced(260), ease: 'Quad.easeOut' });
        this.scene.tweens.add({ targets: bomb, y, duration: this.paced(260), delay: this.paced(260), ease: 'Quad.easeIn' });
        await this.wait(540);
        bomb.destroy();
    }

    explodeAt(x, y) {
        this.soundBoard.play('fire');
        this.soundBoard.play('rumble');
        this.scene.cameras.main.shake(260, 0.008);
        for (const [radius, color] of [[60, 0xff5a2a], [42, 0xff8a3c], [24, 0xffe08a]]) {
            const flame = this.scene.add.circle(x, y, radius, color, 0.75).setScale(0.3).setDepth(865);
            this.scene.tweens.add({ targets: flame, scale: 2, alpha: 0, duration: 420, ease: 'Quad.easeOut', onComplete: () => flame.destroy() });
        }
    }

    async playAssassinate(event) {
        const attackerView = this.views.get(event.attacker);
        const targetView = this.views.get(event.target);
        this.tell(event);
        attackerView.setInvisible(false);
        attackerView.lungeTowards(targetView);
        await this.wait(120);
        this.soundBoard.play('critical');
        targetView.floatText('assassinated', this.styles.red);
        this.showDamage(event);
        await this.wait(900);
    }

    async playStalactite(event) {
        const targetView = this.views.get(event.target);
        await this.rollEventCheck(event, `${event.attacker.name}: the stalactite`);
        this.soundBoard.play('arrow');
        await this.flyProjectile(this.views.get(event.attacker), this.scene.stalactiteView, { name: 'Bolt' });
        if (event.check.isSuccess) {
            this.scene.stalactiteView.fallOn(targetView, this.paced(280));
            await this.wait(280);
            this.soundBoard.play('rumble');
            this.scene.cameras.main.shake(260, 0.008);
            targetView.floatText('crushed', this.styles.red);
            this.showDamage(event);
        }
        await this.wait(800);
    }

    async playCollapse(event) {
        this.tell(event);
        this.views.get(event.target).floatText('collapses', this.styles.pale);
        this.showDamage(event);
        await this.wait(700);
    }

    async playPoison(event) {
        this.tell(event);
        this.soundBoard.play('poison');
        this.views.get(event.target).floatText(`poison ${event.damage}`, this.styles.green);
        this.showDamage(event);
        await this.wait(650);
    }
}
