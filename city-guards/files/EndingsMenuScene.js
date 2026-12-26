class EndingsMenuScene extends Phaser.Scene {
    constructor() {
        super('EndingsMenuScene');
        this.traitorKey = 'jerzy';
        this.preparations = {
            sewersKeep: conspiracy => conspiracy.guards,
            truthTold: conspiracy => [conspiracy.traitor],
            truthHidden: conspiracy => [conspiracy.traitor],
            guardAgainstGuard: conspiracy => conspiracy.colleagues().slice(0, 2)
        };
        this.labels = {
            caseClosed: 'Case closed', shortTrial: 'A short trial', guardAgainstGuard: 'Guard against guard',
            confession: 'Confession, banished', confessionAlone: 'Confession, executed', noWitnesses: 'No witnesses',
            leftTown: 'He left the town', sewersKeep: 'The sewers keep them', truthTold: 'Dead traitor, truth told',
            truthHidden: 'Dead traitor, truth hidden', accusation: 'The accusation', hideout: 'The fight in the hideout'
        };
    }

    create() {
        const styles = new TextStyles();
        this.add.text(640, 90, 'City Guards: endings', styles.make(34, styles.gold)).setOrigin(0.5);
        Object.entries(this.labels).forEach(([key, label], index) =>
            new Button(this, 440 + index % 2 * 400, 190 + Math.floor(index / 2) * 66, 370, 46, label, () => this.open(key)));
    }

    open(key) {
        const dice = new Dice();
        const caseFile = this.registry.get('caseFile');
        const conspiracy = new Conspiracy(new GuardCatalog().createSquad(), dice, this.traitorKey, caseFile);
        conspiracy.dressTraitor('Unbuttoned');
        const fallen = this.preparations[key]?.(conspiracy) ?? [];
        fallen.forEach(guard => guard.takeDamage(guard.maxHp));
        if (key === 'confessionAlone') conspiracy.changeAll(6);
        this.registry.set('conspiracy', conspiracy);
        this.registry.set('sewers', new Sewers(conspiracy.guards, dice, caseFile.released));
        this.registry.set('verdict', new Verdict(conspiracy, caseFile, true));
        if (key === 'accusation') this.scene.start('AccusationScene', { isKoboldAlive: true });
        else if (key === 'hideout') this.scene.start('HideoutFightScene');
        else this.scene.start('EndingScene', { endingKey: key === 'confessionAlone' ? 'confession' : key });
    }
}
