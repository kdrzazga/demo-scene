class DiceHints {
    constructor() {
        this.titles = { attack: 'attack', heal: 'heal', red: 'red indicator', blue: 'blue indicator', energy: 'energy', special: 'S' };
    }

    hintFor(duel, face) {
        const count = duel.pool.count(face);
        const { monster } = duel.activePlayer;
        const effects = {
            attack: () => this.describeAttack(duel, count),
            heal: () => `${monster.name} heals ${count} HP, up to ${monster.maxHp}`,
            red: () => this.describeMove(duel, 'red', count),
            blue: () => this.describeMove(duel, 'blue', count),
            energy: () => `${monster.name} gets ${count} energy to spend on cards`,
            special: () => monster.describeSpecial(count)
        };
        return { title: `${count} × ${this.titles[face]}`, effect: effects[face]() };
    }

    describeAttack(duel, count) {
        const attacker = duel.activePlayer.monster;
        const target = duel.opponent.monster;
        const extraAttack = attacker.extraAttack();
        const claws = extraAttack > 0 ? ` (${count} from dice, ${extraAttack} from Claws)` : '';
        const isPending = duel.phase === 'tossing' || duel.phase === 'choosing track';
        const shield = isPending && target.findShield() ? `, but the Shield will block it` : '';
        return `${attacker.name} hits ${target.name} for ${count + extraAttack} HP${claws}${shield}`;
    }

    describeMove(duel, colour, count) {
        const track = duel.tracks[colour];
        const { monster, direction } = duel.activePlayer;
        const fields = track.fieldsFor(count);
        if (fields === 0) {
            return `Nothing yet: ${monster.name} needs at least ${track.diceForFirstField} to move the ${colour} indicator`;
        }
        return `${monster.name} moves the ${colour} indicator ${fields} ${fields === 1 ? 'field' : 'fields'} to the ${direction < 0 ? 'left' : 'right'}`;
    }
}
