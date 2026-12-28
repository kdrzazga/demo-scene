class AttackScene extends StoryScene {
    constructor() {
        super('AttackScene');
        this.zuzaMetres = 1.65;
    }

    create() {
        this.prepareStory();
        this.registry.set('caseFile', new CaseFile());
        this.playStory();
    }

    async playStory() {
        await this.playAttack();
        this.scene.start('InterrogationScene');
    }

    async playAttack() {
        let street;
        let zuza;
        await this.changePlace('Part I\n\nWednesday evening.\nZuza, the blacksmith\'s cross-eyed daughter, takes out the slops.', () => {
            street = this.enterStreet(true);
            zuza = this.addActor('zuzaBucket', 1120, { metres: this.zuzaMetres, isFacingLeft: true });
        });
        await zuza.walkTo(street.grateX + 92, 150);
        await this.dialogue.say('Zuza', 'Pfui! Something down there smells worse than my bucket.');
        this.soundBoard.play('splash');
        street.splash();
        await this.wait(900);
        zuza.wear('zuza').face(true);
        await this.wait(500);
        await this.ambush(street, zuza);
    }

    async ambush(street, zuza) {
        this.ambience.start('danger');
        this.soundBoard.play('clank');
        street.slideLid(true);
        const kobold = this.addActor('hoodedKobold', street.grateX, { metres: 1.8 });
        await kobold.climbOut();
        zuza.wear('zuzaScared');
        zuza.exclaim('AAAA!', this.styles.gold);
        this.soundBoard.play('scream');
        await zuza.startle();
        this.soundBoard.play('swing');
        await kobold.lunge(52);
        this.soundBoard.play('hit');
        zuza.flash(0xd0342c);
        this.cameras.main.shake(140, 0.005);
        await zuza.walkTo(1120, 360);
        zuza.body.setVisible(false);
        await kobold.lunge(18);
        await kobold.climbDown();
        this.soundBoard.play('clank');
        street.slideLid(false);
        this.ambience.start('night');
        await this.dialogue.say('', 'He cut her left hand, but the smithy was close and she got away.');
    }
}
