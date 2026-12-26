class EndingsMenuScene extends Phaser.Scene {
    constructor() {
        super('EndingsMenuScene');
        this.mercenaryKeys = ['zawisza', 'palladyn', 'lovelas', 'kuba'];
        this.reserveKeys = ['lump', 'dwarf-sg', 'goblin-g'];
    }

    create() {
        const styles = new TextStyles();
        this.add.text(640, 120, 'Try the buy-back and the endings', styles.make(26, styles.gold)).setOrigin(0.5);
        const choices = [
            ['Buy-back with vials', () => this.startAtEntrance(true)],
            ['Buy-back without vials', () => this.startAtEntrance(false)],
            ['Ending: the good old days', () => this.startEnding('goodOldDays', 1)],
            ['Ending: the Baron is dead', () => this.startEnding('baronDead', 2)],
            ['Ending: the next team', () => this.startEnding('nextTeam', 4)],
            ['Ending: new statues', () => this.startEnding('statues', 0)]
        ];
        choices.forEach(([label, onClick], index) => new Button(this, 640, 220 + index * 56, 380, 40, label, onClick));
    }

    prepareExpedition() {
        const expedition = new Expedition(new Dice(), this.mercenaryKeys, 'oldGallery', this.reserveKeys);
        expedition.purse = { gold: 5, silver: 3, copper: 14 };
        this.registry.set('expedition', expedition);
        return expedition;
    }

    startAtEntrance(hasVials) {
        const expedition = this.prepareExpedition();
        for (const key of expedition.branchKeys) this.clearBranch(expedition, key);
        if (hasVials) expedition.mercenaries.forEach(hero => hero.vials.push(new Vial()));
        this.scene.start('EntranceScene');
    }

    clearBranch(expedition, key) {
        expedition.startBranch(key);
        const branch = expedition.branch;
        while (branch.chambers.length < branch.length) {
            branch.enterNextChamber().monsters.forEach(monster => monster.takeDamage(monster.hp));
        }
        branch.returnToEntrance();
    }

    startEnding(ending, deathCount) {
        const expedition = this.prepareExpedition();
        expedition.mercenaries[1].becomeNecromancer();
        [...expedition.mercenaries].reverse().slice(0, deathCount).forEach(hero => hero.takeDamage(hero.hp));
        this.scene.start('EndingScene', { ending });
    }
}
