class HeroPanel {
    constructor(scene, x, y) {
        const styles = new TextStyles();
        this.name = scene.add.text(x, y, '', styles.make(20, styles.gold));
        this.description = scene.add.text(x, y + 28, '', styles.make(14, styles.dim));
        this.stats = scene.add.text(x, y + 54, '', styles.make(16, styles.white));
        this.details = scene.add.text(x, y + 82, '', styles.make(13, styles.pale, { lineSpacing: 4 }));
    }

    show(fighter, shownHp) {
        this.name.setText(fighter.name);
        this.description.setText(fighter.description);
        this.stats.setText(`HP ${shownHp} / ${fighter.maxHp}    AC ${fighter.armorClass()}`);
        this.details.setText([...fighter.weapons.map(weapon => this.describe(weapon)), ...this.describeHero(fighter), ...this.describeSpells(fighter)]);
    }

    describeHero(fighter) {
        if (!fighter.isHero) return [];
        if (fighter.isServant) return [`Serves ${fighter.master.name}`];
        const honor = fighter.hasPassive('honorableFighter') ? `, STR ${fighter.strength}, won ${fighter.honorableWins}` : '';
        const perception = `Perception ${fighter.perception < 0 ? '' : '+'}${fighter.perception}${honor}`;
        return fighter.vials.length > 0 ? [perception, `Dragon's blood: ${fighter.describeVials()}`] : [perception];
    }

    describeSpells(fighter) {
        const spells = fighter.describeSpells();
        return spells ? [`Now: ${spells}`] : [];
    }

    describe(weapon) {
        const accuracy = weapon.saveDifficulty ? `save DC ${weapon.saveDifficulty}` : `+${weapon.attackBonus}`;
        const repeats = weapon.attacks > 1 ? `, ${weapon.attacks} attacks` : '';
        const extra = weapon.extraDamage ? ` and ${weapon.extraDamage.formula} ${weapon.extraDamage.kind}` : '';
        return `${weapon.name} ${accuracy}, ${weapon.damage}${extra}${repeats}`;
    }
}
