class EndingScene extends StoryScene {
    constructor() {
        super('EndingScene');
        this.guardPlaces = [240, 330, 420, 510];
        this.officerPlace = 760;
        this.judgePlace = { x: 930, y: 420 };
        this.builders = {
            guardhouse: ending => this.buildGuardhouse(ending),
            court: ending => this.buildCourt(ending),
            street: ending => this.buildStreet(ending)
        };
    }

    create({ endingKey }) {
        this.prepareStory();
        this.conspiracy = this.registry.get('conspiracy');
        this.playStory(new Epilogue(this.conspiracy, this.registry.get('verdict')).tell(endingKey));
    }

    async playStory(ending) {
        await this.changePlace(ending.opening, () => this.builders[ending.place](ending));
        if (ending.hasRats) this.releaseRats();
        for (const [speaker, text] of ending.lines) await this.dialogue.say(speaker, text);
        if (ending.isTraitorTaken) await this.takeTraitorAway();
        if (ending.isKoboldLeaving) await this.kobold.walkTo(1380, 220);
        await this.showSummary(ending);
    }

    lineUp() {
        const living = this.conspiracy.guards.filter(guard => guard.isAlive());
        return new Map(living.map((guard, index) => [guard, this.addActor(guard.look, this.guardPlaces[index])]));
    }

    buildGuardhouse() {
        this.enterGuardhouse();
        this.actors = this.lineUp();
        this.addActor('heniek', this.officerPlace, { metres: 1.8, isFacingLeft: true });
    }

    buildCourt() {
        const court = this.enterCourt();
        this.addActor('judge', this.judgePlace.x, { y: this.judgePlace.y, isFacingLeft: true });
        court.addBench(this.judgePlace.x);
        this.actors = this.lineUp();
        this.actors.get(this.conspiracy.traitor).body.setX(700);
    }

    buildStreet({ isKoboldLeaving, hasRats }) {
        const { traitor, fugitive } = this.conspiracy;
        this.street = this.enterStreet(true);
        if (hasRats) this.addActor('heniek', 800, { metres: 1.8, isFacingLeft: true });
        if (!isKoboldLeaving) return;
        this.addActor(traitor.look, 420);
        this.kobold = this.addActor(fugitive.key, 720, { metres: fugitive.metres, isFacingLeft: true });
    }

    releaseRats() {
        this.soundBoard.play('clank');
        this.street.slideLid(true);
        for (let index = 0; index < 7; index++) {
            const rat = this.addActor('giantRat', this.street.grateX, { metres: 0.7, y: this.footLine + 4 + index * 5 });
            rat.body.setVisible(false);
            this.time.delayedCall(500 + index * 420, () => {
                rat.body.setVisible(true);
                rat.walkTo(index % 2 === 0 ? -80 : 1360, 190 + index * 22);
            });
        }
    }

    async takeTraitorAway() {
        const actor = this.actors.get(this.conspiracy.traitor);
        await actor.walkTo(1360, 150);
    }

    async showSummary(ending) {
        await this.fade(this.curtain, 1);
        const title = this.add.text(640, 150, ending.title, this.styles.make(44, this.styles.gold)).setOrigin(0.5).setDepth(501).setAlpha(0);
        this.caption.setText(`${ending.summary}\n\nGuards alive: ${this.conspiracy.guards.filter(guard => guard.isAlive()).length} of 4`).setY(300).setAlpha(0);
        this.soundBoard.play('page');
        await this.fade([title, this.caption], 1);
        const choice = await this.dialogue.choose('The end.', this.restartOptions());
        this.registry.remove(['conspiracy', 'sewers', 'verdict']);
        this.scene.start(choice);
    }

    restartOptions() {
        return [
            { key: 'DealScene', label: 'Play Part II again' },
            { key: 'AttackScene', label: 'Play from the beginning' },
            { key: 'EndingsMenuScene', label: 'Other endings' }
        ].filter(({ key }) => this.scene.get(key));
    }
}
