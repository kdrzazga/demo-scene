class CastleScene extends CampScene {
    constructor() {
        super('CastleScene');
        this.mood = 'castle';
        this.steps = [
            { label: 'Climb over the rubble', act: () => this.climbRubble() },
            { label: 'Move the fallen beams', act: () => this.moveBeams() },
            { label: 'Take the path to the mine', act: () => this.walkToMine() }
        ];
    }

    create() {
        const styles = new TextStyles();
        this.expedition = this.currentExpedition();
        this.pick = null;
        this.createStage([], null);
        this.add.text(640, 26, 'The castle ruins', styles.make(22, styles.gold)).setOrigin(0.5);
        if (this.expedition.castleProgress === 0) {
            this.rollLog.add('The Baron\'s castle. A ruined gold smelter leans against its wall. The way to the mine leads through both.');
        }
        this.offerActions();
    }

    createBackdrop() {
        return new CastleBackdrop(this, this.panelTop, this.expedition.castleProgress);
    }

    offerActions() {
        this.openChoosing();
        const step = this.steps[this.expedition.castleProgress];
        this.actionBar.show('Click a mercenary to change rows.', [
            { label: step.label, onClick: () => this.perform(step.act) },
            ...this.supplyChoices()
        ]);
    }

    async climbRubble() {
        this.expedition.castleProgress = 1;
        this.rollLog.add('Bricks, roof tiles, half a coat of arms. Nobody has cleaned here since the Baron vanished.');
        this.soundBoard.play('rumble');
        this.cameras.main.shake(300, 0.004);
        await this.animator.wait(1000);
        this.scene.restart();
        return true;
    }

    async moveBeams() {
        this.rollLog.add('The beams fall into the cellar of the smelter. The cellar squeaks.');
        this.soundBoard.play('rumble');
        this.cameras.main.shake(400, 0.007);
        await this.animator.wait(1300);
        this.scene.start('CastleFightScene');
        return true;
    }

    walkToMine() {
        this.rollLog.add('The path goes down the slope towards the Młynówka. Durgin and Tolek wait at the entrance to the mine.');
        this.scene.start('EntranceScene');
        return true;
    }
}
