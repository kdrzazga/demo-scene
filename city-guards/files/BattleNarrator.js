class BattleNarrator {
    constructor() {
        this.tellers = {
            initiative: event => this.tellInitiative(event),
            attack: event => this.tellAttack(event),
            save: event => this.tellSave(event),
            heal: event => this.tellHeal(event),
            protection: event => `${event.fighter.name} reads a protection scroll: invincible for ${event.rounds} rounds`,
            status: event => `${event.fighter.name} ${event.text}`,
            hide: event => `${event.fighter.name} hides, ${this.checkRoll(event.check)}`,
            hex: event => this.tellHex(event),
            fire: event => `Sewer Fire burns ${event.hits.map(hit => hit.target.name).join(' and ')}`,
            blast: event => `${event.attacker.name} uses: ${event.name}`,
            repel: event => this.tellRepel(event),
            bribe: event => `${event.fighter.name} pays ${event.silver} silver and runs. Nobody has seen anything`
        };
    }

    tell(event) {
        return this.tellers[event.type](event);
    }

    tellInitiative(event) {
        return 'Initiative: ' + event.entries.map(entry => `${entry.fighter.name} ${entry.isSnared ? 'acts last, tangled in a snare' : entry.total}`).join(', ');
    }

    tellAttack(event) {
        const notes = event.notes.length ? ` (${event.notes.join(', ')})` : '';
        const result = event.isHit ? `, ${this.damageOf(event)}` : '';
        return `${event.attacker.name}, ${event.weapon.name}: ${this.attackRoll(event)}${result}${notes}`;
    }

    tellSave(event) {
        const protection = event.isWarded ? ', stopped by the scroll' : '';
        const result = event.isHit ? `, ${this.damageOf(event)}` : protection;
        return `${event.attacker.name}, ${event.weapon.name}: ${event.target.name} saves, ${this.checkRoll(event.check)}${result}`;
    }

    tellHeal(event) {
        const source = event.user === event.target ? event.label : `${event.label} from ${event.user.name}`;
        return `${source}: ${event.target.name} regains ${event.amount} HP`;
    }

    tellHex(event) {
        const effect = event.check.isSuccess ? '' : '. Attacks at a disadvantage for 2 turns';
        return `${event.attacker.name} hexes ${event.target.name}: Wisdom ${this.checkRoll(event.check)}${effect}`;
    }

    tellFireHit(hit) {
        if (hit.isWarded) return `${hit.target.name} is protected by the scroll`;
        return `${hit.target.name}, Dexterity ${this.checkRoll(hit.check)}, ${this.damageOf(hit)}`;
    }

    tellBlastHit(event, hit) {
        if (!hit.check) return `${hit.target.name} is in smoke: attacks at a disadvantage for 2 turns`;
        const save = event.effect === 'fire' ? 'Dexterity' : 'Constitution';
        const poison = event.effect === 'poison' && !hit.check.isSuccess && hit.hpAfter > 0 ? '. Poisoned' : '';
        return `${hit.target.name}, ${save} ${this.checkRoll(hit.check)}, ${this.damageOf(hit)}${poison}`;
    }

    tellRepel(event) {
        const charges = event.chargesLeft === 0 ? 'It is empty now' : `Charges left: ${event.chargesLeft}`;
        const rebound = event.rebound ? ` ${event.spellName} flies back${this.reboundOf(event.rebound)}.` : '';
        return `${event.target.name}'s amulet repels ${event.spellName}.${rebound} ${charges}`;
    }

    reboundOf(rebound) {
        return rebound.damage > 0 ? `: ${this.damageOf(rebound)}` : ` and hexes ${rebound.target.name}`;
    }

    attackRoll(event) {
        return `${this.sum(event)} vs AC ${event.armorClass}: ${this.attackVerdict(event)}`;
    }

    attackVerdict(event) {
        if (event.isWarded) return 'stopped by the scroll';
        if (event.isCritical) return 'critical hit';
        return event.isHit ? 'hit' : 'miss';
    }

    checkRoll(check) {
        return `${this.sum(check)} vs ${check.difficulty}: ${check.isSuccess ? 'success' : 'failure'}`;
    }

    sum(roll) {
        return `${roll.natural} ${roll.bonus < 0 ? '-' : '+'} ${Math.abs(roll.bonus)} = ${roll.total}`;
    }

    damageOf(hit) {
        const death = hit.hpAfter > 0 ? '' : `. ${hit.target.deathNote}`;
        return `${hit.damage} to ${hit.target.name}${death}`;
    }
}
