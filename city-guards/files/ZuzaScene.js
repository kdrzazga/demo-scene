class ZuzaScene extends StoryScene {
    constructor() {
        super('ZuzaScene');
        this.zuzaMetres = 1.65;
        this.places = { door: 120, zuza: 470, heniek: 640, andrzej: 930, maciek: 1070 };
    }

    create() {
        this.prepareStory();
        this.caseFile = this.registry.get('caseFile');
        this.playStory();
    }

    async playStory() {
        await this.playIdentification();
        await this.playScream();
        this.scene.start(this.caseFile.hasChased ? 'ChaseFightScene' : 'AftermathScene');
    }

    async playIdentification() {
        await this.changePlace('The guardhouse, half an hour later.',
            () => this.buildGuardhouse());
        await this.dialogue.say('Commandant Heniek', this.describeInterrogation());
        await this.zuza.walkTo(this.places.zuza);
        this.zuza.face(true);
        await this.dialogue.say('Zuza', 'Good morning, commandant!');
        await this.dialogue.say('Commandant Heniek', 'I am over here, Zuza.');
        this.zuza.face(false);
        await this.heniek.nod();
        const condemnedKey = await this.chooseCulprit();
        this.caseFile.condemn(condemnedKey);
        await this.holdTrial();
    }

    describeInterrogation() {
        const confessed = this.caseFile.suspects.filter(suspect => suspect.isBeaten);
        if (confessed.length === 2) return 'Both of them have confessed. Wonderful. There was only ONE attacker!';
        if (confessed.length === 1) return `${confessed[0].name} has confessed, I hear. I can also see how. Let us ask Zuza.`;
        return 'Andrzej and Maciek. Two kobolds, two scars on the left cheek, and nobody is any wiser.';
    }

    buildGuardhouse() {
        this.enterGuardhouse();
        this.guards = [['teksasu', 210], ['jerzy', 290], ['olaf', 800], ['elandor', 1220]]
            .map(([look, x]) => this.addActor(look, x, { y: this.footLine - 26, isFacingLeft: x > 640 }));
        this.heniek = this.addActor('heniek', this.places.heniek, { metres: 1.8, isFacingLeft: true });
        this.kobolds = Object.fromEntries(this.caseFile.suspects.map(({ key, metres }) =>
            [key, this.addActor(key, this.places[key], { metres, isFacingLeft: true })]));
        this.zuza = this.addActor('zuzaBandaged', this.places.door, { metres: this.zuzaMetres });
    }

    async chooseCulprit() {
        while (this.caseFile.suspectsNotShown().length > 0) {
            const choice = await this.dialogue.choose(this.promptForShowing(), this.optionsForShowing());
            if (choice === 'heniek') return this.letHeniekDecide();
            if (choice === 'accept') return this.caseFile.shownKeys[0];
            await this.showToZuza(choice);
        }
        await this.dialogue.say('Commandant Heniek', 'Zuza. There was ONE kobold. Guards, make up your minds, the judge is waiting.');
        const verdict = await this.dialogue.choose('Who attacked Zuza?', [
            ...this.caseFile.suspects.map(({ key, name }) => ({ key, label: `It was ${name}` })),
            { key: 'heniek', label: 'Let Heniek decide' }
        ]);
        return verdict === 'heniek' ? this.letHeniekDecide() : verdict;
    }

    promptForShowing() {
        return this.caseFile.shownKeys.length === 0 ? 'Whom do you show to Zuza?' : 'Is that enough for you?';
    }

    optionsForShowing() {
        const suspects = this.caseFile.suspectsNotShown()
            .map(({ key, name, metres }) => ({ key, label: `Show her ${name} (${metres.toFixed(2)} m)` }));
        const [recognized] = this.caseFile.shownKeys;
        return recognized
            ? [{ key: 'accept', label: `Yes, it was ${this.caseFile.suspect(recognized).name}` }, ...suspects]
            : [...suspects, { key: 'heniek', label: 'Let Heniek decide' }];
    }

    async showToZuza(key) {
        const { name } = this.caseFile.suspect(key);
        const kobold = this.kobolds[key];
        const isSecond = this.caseFile.shownKeys.length > 0;
        this.caseFile.showToZuza(key);
        await kobold.walkTo(this.places.heniek + 120, 130);
        await this.dialogue.say('Commandant Heniek', `Look closely, Zuza. Is this the one? This is ${name}.`);
        this.zuza.wear('zuzaPointing').face(true);
        this.zuza.exclaim('HIM!', this.styles.red);
        await this.zuza.startle();
        await this.dialogue.say('Zuza', isSecond
            ? 'That is him! This time I am completely sure!'
            : 'That is him! I would know that face anywhere!');
        await this.dialogue.say(name, isSecond ? 'She is looking at the window!' : 'She is not even looking at me!');
        this.zuza.wear('zuzaBandaged').face(false);
        await kobold.walkTo(this.places[key], 130);
        kobold.face(true);
    }

    async letHeniekDecide() {
        const { key, name } = Phaser.Utils.Array.GetRandom(this.caseFile.suspects);
        await this.heniek.startle();
        this.heniek.face(false);
        await this.dialogue.say('Commandant Heniek', `I have had no breakfast. It was ${name}. Next case!`);
        return key;
    }

    async holdTrial() {
        const { executed, released } = this.caseFile;
        this.soundBoard.play('bell');
        await this.playExecution();
        await this.changePlace(`${released.name} is free to go.`, () => {
            this.buildGuardhouse();
            this.kobolds[executed.key].body.setVisible(false);
            this.zuza.body.setX(this.places.zuza);
        });
        await this.dialogue.say('Commandant Heniek', `${released.name}, get out of my sight.`);
        await this.leaveThroughDoor(this.kobolds[released.key], 200);
        await this.dialogue.say('Zuza', 'Thank you, dear guards. At last I can sleep in peace.');
        await this.leaveThroughDoor(this.zuza, 150);
    }

    async playExecution() {
        const { key, name, metres } = this.caseFile.executed;
        await this.changePlace(`Within the hour a judge comes. The trial is short.\n\n${name} is executed.`, () => {
            this.enterStreet(false);
            new Scaffold(this, this.stage);
            this.addActor(`${key}Dead`, 730, { metres, y: 394 }).lieDown();
            this.addActor('judge', 800, { y: 412, isFacingLeft: true });
            [90, 180, 270].forEach(x => this.addActor('townsman', x));
            this.zuza = this.addActor('zuzaBandaged', 370, { metres: this.zuzaMetres, isFacingLeft: true });
            this.heniek = this.addActor('heniek', 950, { metres: 1.8, isFacingLeft: true });
            this.olaf = this.addActor('olaf', 1050, { isFacingLeft: true });
            ['elandor', 'jerzy', 'teksasu'].forEach((look, index) => this.addActor(look, 1115 + index * 55, { isFacingLeft: true }));
        });
        await this.moveCloser(660, 350, 1.8);
        await this.dialogue.say('Judge', 'Justice has been done. Who pays for the rope?');
        await this.moveCloser(640, 256, 1);
        await this.dialogue.say('Zuza', 'Serves him right! Which way is the scaffold?');
        await this.olaf.nod();
        await this.dialogue.say('Olaf', `${name} kept saying it was not him. Until the very end.`);
        await this.dialogue.say('Commandant Heniek', 'They all say that. Back to the guardhouse!');
    }

    async leaveThroughDoor(actor, speed) {
        await actor.walkTo(this.places.door, speed);
        await this.fade(actor.body, 0);
    }

    async playScream() {
        this.ambience.stop();
        await this.wait(1300);
        this.soundBoard.play('scream');
        this.cameras.main.shake(350, 0.006);
        const cry = this.add.text(this.places.door + 70, 170, 'AAAAA!', this.styles.make(46, this.styles.red, { stroke: '#120c08', strokeThickness: 8 }))
            .setOrigin(0.5).setAngle(-8);
        this.stage.add(cry);
        await Promise.all([this.heniek, ...this.guards].map(actor => actor.startle()));
        [this.heniek, ...this.guards].forEach(actor => actor.face(true));
        const choice = await this.dialogue.choose('A scream, right outside!', [
            { key: 'run', label: 'Run out!' },
            { key: 'stay', label: 'Stay inside' }
        ]);
        this.caseFile.hasRunOut = choice === 'run';
        await (this.caseFile.hasRunOut ? this.playRunningOut() : this.playStayingInside());
    }

    async playRunningOut() {
        const { key, name, metres } = this.caseFile.released;
        let street;
        let kobold;
        await Promise.all(this.guards.map(guard => this.leaveThroughDoor(guard, 420)));
        await this.changePlace('Too late.', () => {
            street = this.enterStreet(false);
            street.slideLid(true);
            this.addActor('zuzaDead', 810, { metres: this.zuzaMetres }).lieDown();
            kobold = this.addActor(`${key}Armed`, 650, { metres, isFacingLeft: true });
            this.guards = ['olaf', 'elandor', 'jerzy', 'teksasu'].map((look, index) => this.addActor(look, 20 - index * 60));
        });
        kobold.exclaim('!', this.styles.gold);
        await Promise.all([
            this.escapeIntoSewer(street, kobold),
            ...this.guards.map((guard, index) => guard.walkTo(430 - index * 74, 230))
        ]);
        await this.moveCloser(700, 400, 1.6);
        await this.dialogue.say('Strażnik Teksasu', 'Zuza... She is dead.');
        await this.dialogue.say('Olaf', `${name}! It was ${name} all along!`);
        await this.dialogue.say('Jerzy', 'Then who did we just send to the scaffold?');
        const choice = await this.dialogue.choose('The grate is still open.', [
            { key: 'chase', label: 'After him!' },
            { key: 'stop', label: 'Let him go' }
        ]);
        this.caseFile.hasChased = choice === 'chase';
        await this.moveCloser(640, 256, 1);
        if (this.caseFile.hasChased) await this.climbDown(street);
    }

    async climbDown(street) {
        for (const guard of this.guards) {
            await guard.walkTo(street.grateX, 420);
            await guard.climbDown();
        }
    }

    async escapeIntoSewer(street, kobold) {
        await this.wait(350);
        await kobold.leapTo(street.grateX, this.footLine, 70, 520);
        await kobold.climbDown();
        this.soundBoard.play('clank');
    }

    async playStayingInside() {
        await this.dialogue.say('Commandant Heniek', 'Probably a cat.');
        const townsman = this.addActor('townsman', this.places.door);
        await townsman.walkTo(this.places.zuza - 60, 340);
        await townsman.startle();
        await this.dialogue.say('Townsman', `Zuza is dead! ${this.caseFile.released.name} killed her and jumped into the sewers. The whole street saw it! Where were you?`);
        await this.dialogue.say('Commandant Heniek', '...');
        await this.playFindingZuza();
    }

    async playFindingZuza() {
        await this.changePlace('Too late.', () => {
            this.enterStreet(false);
            this.addActor('zuzaDead', 810, { metres: this.zuzaMetres }).lieDown();
            ['olaf', 'elandor', 'jerzy', 'teksasu'].forEach((look, index) => this.addActor(look, 480 - index * 74));
            this.heniek = this.addActor('heniek', 900, { metres: 1.8, isFacingLeft: true });
            [1010, 1090].forEach(x => this.addActor('mourner', x, { isFacingLeft: true }));
        });
        await this.moveCloser(720, 400, 1.6);
        await this.dialogue.say('Jerzy', 'Then who did we just send to the scaffold?');
        await this.dialogue.say('Commandant Heniek', 'Inside. All of you. Now.');
    }
}
