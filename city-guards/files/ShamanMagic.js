class ShamanMagic {
    constructor(battle) {
        this.battle = battle;
        this.spark = { name: 'Green Spark', isRanged: true, isMagic: true, attackBonus: 4, damage: '1d8+2', attacks: 1 };
        this.saveDifficulty = 12;
        this.fireDamage = '2d6';
        this.mostFireTargets = 2;
        this.hexTurns = 2;
        this.names = { greenSpark: 'Green Spark', weakeningHex: 'Weakening Hex', sewerFire: 'Sewer Fire' };
        this.casters = {
            greenSpark: shaman => this.castGreenSpark(shaman),
            weakeningHex: shaman => this.castWeakeningHex(shaman),
            sewerFire: shaman => this.castSewerFire(shaman)
        };
    }

    act(shaman) {
        if (this.isLastOne(shaman)) return this.battle.strikeWithWeapon(shaman, shaman.weapons[0]);
        const spell = this.chooseSpell(shaman);
        shaman.lastSpell = spell;
        return this.casters[spell](shaman);
    }

    isLastOne(shaman) {
        return !this.battle.monsters.some(monster => monster !== shaman && monster.isAlive());
    }

    chooseSpell(shaman) {
        const isFirstSpell = shaman.lastSpell === null;
        if (isFirstSpell && this.canCastFire(shaman)) return 'sewerFire';
        if (shaman.spells.weakeningHex > 0 && this.hexTarget()) return 'weakeningHex';
        return this.canCastFire(shaman) ? 'sewerFire' : 'greenSpark';
    }

    canCastFire(shaman) {
        return shaman.spells.sewerFire > 0 && shaman.lastSpell !== 'sewerFire' && this.fireTargetCount() > 0;
    }

    fireTargetCount() {
        return Math.min(this.mostFireTargets, this.battle.livingGuards().length - 1);
    }

    hexTarget() {
        const candidates = this.battle.livingGuards()
            .filter(guard => guard.hexedTurns === 0 && this.battle.damageDealtBy(guard) > 0);
        return candidates.sort((first, second) => this.battle.damageDealtBy(second) - this.battle.damageDealtBy(first))[0];
    }

    castGreenSpark(shaman) {
        const target = this.battle.dice.pick(this.battle.livingGuards());
        if (target.canRepelMagic()) return [this.repel(shaman, target, 'greenSpark')];
        return [this.battle.strike(shaman, this.spark, target)];
    }

    castWeakeningHex(shaman) {
        const target = this.hexTarget();
        shaman.spells.weakeningHex--;
        if (target.canRepelMagic()) return [this.repel(shaman, target, 'weakeningHex')];
        const check = this.battle.dice.check(target.saves.wisdom, this.saveDifficulty);
        if (!check.isSuccess) target.hexedTurns = this.hexTurns;
        return [{ type: 'hex', attacker: shaman, target, check }];
    }

    castSewerFire(shaman) {
        const targets = this.battle.dice.pickSeveral(this.battle.livingGuards(), this.fireTargetCount());
        shaman.spells.sewerFire--;
        const events = [{ type: 'status', fighter: shaman, text: 'casts Sewer Fire' }];
        const burned = targets.filter(target => !target.canRepelMagic());
        if (burned.length > 0) events.push(this.burn(shaman, burned));
        for (const target of targets.filter(candidate => !burned.includes(candidate))) {
            events.push(this.repel(shaman, target, 'sewerFire'));
        }
        return events;
    }

    burn(shaman, targets) {
        const fullDamage = this.battle.dice.rollFormula(this.fireDamage);
        const hits = targets.map(target => {
            const check = this.battle.dice.check(target.saves.dexterity, this.saveDifficulty);
            const isWarded = target.isInvincible();
            const reducedDamage = check.isSuccess ? Math.floor(fullDamage / 2) : fullDamage;
            const damage = isWarded ? 0 : reducedDamage;
            this.battle.wound(target, damage);
            return { target, check, isWarded, damage, hpAfter: target.hp };
        });
        return { type: 'fire', attacker: shaman, hits };
    }

    repel(shaman, target, spell) {
        const { chargesLeft, isRebound } = target.amulet.repel(this.battle.dice);
        const rebound = isRebound ? this.strikeBack(shaman, spell) : null;
        return { type: 'repel', attacker: shaman, target, spellName: this.names[spell], chargesLeft, rebound };
    }

    strikeBack(shaman, spell) {
        if (spell === 'weakeningHex') {
            const turnBeingPlayed = 1;
            shaman.hexedTurns = this.hexTurns + turnBeingPlayed;
            return { target: shaman, damage: 0, hpAfter: shaman.hp };
        }
        const damage = this.battle.dice.rollFormula(spell === 'sewerFire' ? this.fireDamage : this.spark.damage);
        this.battle.wound(shaman, damage);
        return { target: shaman, damage, hpAfter: shaman.hp };
    }
}
