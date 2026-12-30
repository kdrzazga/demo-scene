class AftermathScene extends StoryScene {
    constructor() {
        super('AftermathScene');
        this.guardPlaces = [250, 340, 430, 520];
        this.heniekPlace = 760;
    }

    create() {
        this.prepareStory();
        this.caseFile = this.registry.get('caseFile');
        this.playStory();
    }

    async playStory() {
        const { executed, released } = this.caseFile;
        await this.changePlace(this.describeReturn(), () => this.buildGuardhouse());
        await this.dialogue.say('Commandant Heniek', this.greeting());
        await this.dialogue.say('Olaf', `${released.name} got away, commandant.`);
        await this.heniek.startle();
        await this.dialogue.say('Commandant Heniek', `So we executed ${executed.name}, who did nothing, and thanked ${released.name}, who did it. Splendid work.`);
        await this.dialogue.say('Commandant Heniek', 'Not a word of this to anyone. Dismissed.');
        await this.playFuneral();
        this.scene.start('DealScene');
    }

    async playFuneral() {
        await this.changePlace('The whole town mourns Zuza.', () => {
            this.enterStreet(true);
            new Bier(this, this.stage);
            this.addActor('zuzaDead', 722, { metres: 1.65, y: 388 }).lieDown();
            [170, 250, 330].forEach(x => this.addActor('mourner', x));
            this.heniek = this.addActor('heniek', 900, { metres: 1.8, isFacingLeft: true });
            ['olaf', 'elandor', 'jerzy', 'teksasu'].forEach((look, index) => this.addActor(look, 990 + index * 70, { isFacingLeft: true }));
        });
        await this.moveCloser(640, 380, 1.8);
        await this.dialogue.say('Commandant Heniek', 'She greeted me every morning. Never once in the right direction.');
        await this.moveCloser(640, 256, 1);
        await this.dialogue.say('', 'Nobody says a word. The kobold is still down there.');
    }

    describeReturn() {
        if (this.caseFile.chaseEnding === 'gas') return 'The squad crawls out of the sewers, coughing and green in the face.';
        if (this.caseFile.chaseEnding === 'beaten') return 'The squad wakes up on the street, wet and bitten.\nSomeone has pulled them out of the sewers.';
        return 'The guardhouse, an hour later.';
    }

    greeting() {
        if (this.caseFile.hasChased) return 'You stink. Stay by the door.';
        return this.caseFile.hasRunOut ? 'You saw him, and you let him go?' : 'A cat, I said. It was not a cat.';
    }

    buildGuardhouse() {
        this.enterGuardhouse();
        ['teksasu', 'jerzy', 'elandor', 'olaf'].forEach((look, index) => this.addActor(look, this.guardPlaces[index]));
        this.heniek = this.addActor('heniek', this.heniekPlace, { metres: 1.8, isFacingLeft: true });
    }
}
