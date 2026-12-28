class FighterPanel {
    constructor(scene, x, y) {
        const styles = new TextStyles();
        this.name = scene.add.text(x, y, '', styles.make(20, styles.gold));
        this.description = scene.add.text(x, y + 28, '', styles.make(14, styles.dim));
        this.stats = scene.add.text(x, y + 54, '', styles.make(16, styles.white));
        this.details = scene.add.text(x, y + 82, '', styles.make(13, styles.pale, { lineSpacing: 3 }));
    }

    show(fighter, shownHp, note = '') {
        const effects = fighter.describeEffects();
        this.name.setText(fighter.name);
        this.description.setText(fighter.description);
        this.stats.setText(`HP ${shownHp} / ${fighter.maxHp}    AC ${fighter.armorClass}`);
        this.details.setText([
            ...fighter.weapons.map(weapon => this.describeWeapon(weapon)),
            fighter.isGuard && fighter.amulet && `Protection amulet: ${fighter.amulet.describe()}`,
            fighter.isGuard && fighter.describeSpecialSupplies() && `Carries: ${fighter.describeSpecialSupplies()}`,
            effects && `Now: ${effects}`,
            note
        ].filter(Boolean));
    }

    describeWeapon(weapon) {
        const accuracy = weapon.save ? `save ${weapon.saveDifficulty}` : `+${weapon.attackBonus}`;
        const repeats = weapon.attacks > 1 ? `, ${weapon.attacks} attacks` : '';
        const damage = weapon.damage === '1d1' ? '1' : weapon.damage;
        const poison = weapon.poison ? ` and ${weapon.poison.damage} poison` : '';
        return `${weapon.name} ${accuracy}, ${damage}${poison}${repeats}`;
    }
}
