class BattleNarrator {
    constructor() {
        this.fadeTexts = {
            magicShield: 'The magic shield fades from',
            weaken: 'The weakness leaves'
        };
        this.tellers = {
            initiative: event => this.tellInitiative(event),
            turn: () => null,
            rings: event => this.tellRings(event),
            attack: event => this.tellAttack(event),
            save: event => this.tellSave(event),
            heal: event => `${event.label}: ${event.target.name} regains ${event.amount} HP`,
            status: event => `${event.fighter.name} ${event.text}`,
            poison: event => `Poison: ${this.damageOf(event)}`,
            light: event => `${event.fighter.name}, Produce Flame: ${this.checkRoll(event.check)}`,
            gaze: event => `${event.attacker.name} stares at ${event.target.name}: CON ${this.checkRoll(event.check)}${this.gazeEffect(event)}`,
            breath: event => `${event.attacker.name} breathes fire`,
            whirlwind: event => `${event.attacker.name} whirls his club`,
            collapse: event => `${event.target.name} collapses without a master`,
            bomb: event => `${event.attacker.name} tosses a bomb`,
            assassinate: event => `${event.attacker.name} assassinates ${event.target.name}. ${event.target.deathNote}`,
            stalactite: event => this.tellStalactite(event),
            spell: event => `${event.fighter.name} reads a scroll. ${event.text}`,
            fade: event => `${this.fadeTexts[event.key]} ${event.target.name}`,
            outcome: event => event.outcome === 'victory' ? 'The chamber is clear' : 'The fight is lost'
        };
    }

    tell(event) {
        return this.tellers[event.type](event);
    }

    tellInitiative(event) {
        return 'Initiative: ' + event.entries.map(entry => `${entry.fighter.name} ${entry.total}`).join(', ');
    }

    tellRings(event) {
        const totals = event.entries.map(entry => `${entry.hero.name} ${entry.check.total}`).join(', ');
        const sight = event.hasSpottedRings
            ? 'Three rings on his right paw: red, green and blue. The Baron\'s rings!'
            : 'Something glitters on his paw, but no one can tell what.';
        return `A closer look at the dragon, ${totals}. ${sight}`;
    }

    tellAttack(event) {
        const roll = this.attackRoll(event);
        if (!event.isHit) return `${event.attacker.name}, ${event.weapon.name}: ${roll}`;
        const notes = event.notes.length ? ` (${event.notes.join(', ')})` : '';
        return `${event.attacker.name}, ${event.weapon.name}: ${roll}, ${this.damageOf(event)}${notes}`;
    }

    tellSave(event) {
        const result = event.isHit ? `, ${this.damageOf(event)}` : '';
        return `${event.attacker.name}, ${event.weapon.name}: ${this.saveRoll(event)}${result}`;
    }

    attackRoll(event) {
        return `${this.sum(event)} vs AC ${event.armorClass}: ${this.attackVerdict(event)}`;
    }

    whirlwindRoll(event) {
        return `${event.strikes.filter(strike => strike.isHit).length} of ${event.strikes.length} hit`;
    }

    saveRoll(event) {
        return `${event.target.name} saves ${this.sum(event)} vs ${event.difficulty}: ${event.isHit ? 'failed' : 'saved'}`;
    }

    attackVerdict(event) {
        if (event.isCritical) return 'critical hit';
        return event.isHit ? 'hit' : 'miss';
    }

    sum(event) {
        const sign = event.bonus < 0 ? '-' : '+';
        return `${event.natural} ${sign} ${Math.abs(event.bonus)} = ${event.total}`;
    }

    tellBreathHit(hit) {
        if (!hit.check) return `Sudden fire: ${this.damageOf(hit)}`;
        return `${hit.target.name}, DEX ${this.checkRoll(hit.check)}, ${this.damageOf(hit)}`;
    }

    tellBombHit(hit) {
        return `Bomb: ${this.damageOf(hit)}`;
    }

    tellStalactite(event) {
        const result = event.check.isSuccess ? `. It falls on ${event.target.name}. ${event.target.deathNote}` : '. It still hangs';
        return `${event.attacker.name} shoots the stalactite, ${this.checkRoll(event.check)}${result}`;
    }

    gazeEffect(event) {
        if (event.check.isSuccess) return '';
        return event.target.isPetrified ? '. Turned to stone' : '. Loses a turn';
    }

    checkRoll(check) {
        return `${this.sum(check)} vs ${check.difficulty}: ${check.isSuccess ? 'success' : 'failure'}`;
    }

    damageOf(event) {
        if (event.isAbsorbed) return `dragon's blood absorbs ${event.damage} for ${event.target.name}`;
        return `${event.damage} to ${event.target.name}${this.deathOf(event)}`;
    }

    deathOf(event) {
        if (event.hpAfter > 0) return '';
        return `. ${event.target.deathNote}`;
    }
}
