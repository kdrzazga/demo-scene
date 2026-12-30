class DealScene extends StoryScene {
    constructor() {
        super('DealScene');
        this.guardPlaces = { olaf: 300, elandor: 480, teksasu: 660, jerzy: 840 };
        this.flavours = { olaf: 'an honest face', elandor: 'quick hands', teksasu: 'nobody would think of him', jerzy: 'the best liar' };
        this.buttonColor = 0xffd04a;
        this.escortSpeed = 130;
    }

    create() {
        this.prepareStory();
        this.caseFile = this.registry.get('caseFile');
        this.guards = new GuardCatalog().createSquad();
        this.registry.remove('sewers');
        this.playStory();
    }

    async playStory() {
        await this.chooseTraitor();
        await this.playFirstMeeting();
        while (await this.chooseFate() === 'arrest') {
            await this.playArrest();
            await this.playNextMeeting();
        }
        await this.playDeal();
        await this.changePlace('The same day the merchant Haselbach is found dead.\n\nThe whole street has seen the kobold.\nHe jumped into the sewers.', () => {});
        this.scene.start('BriefingScene');
    }

    async chooseTraitor() {
        await this.changePlace('Part II\n\nTwo years later.', () => {
            this.enterGuardhouse();
            this.guards.forEach(({ look }) => this.addActor(look, this.guardPlaces[look]));
        });
        await this.dialogue.say('', 'Twenty years ago the merchant Haselbach ruined a rich family. The youngest son had to go to work, and joined the City Guard.');
        await this.dialogue.say('', 'He has never told anyone. He is one of these four, and he is you.');
        const traitorKey = await this.dialogue.choose('Who are you? If this guard dies, the game ends.', this.guards.map(({ key, name }) => ({ key, label: `${name}: ${this.flavours[key]}` })));
        this.conspiracy = new Conspiracy(this.guards, new Dice(), traitorKey, this.caseFile);
        this.registry.set('conspiracy', this.conspiracy);
    }

    async playFirstMeeting() {
        const { traitor, fugitive } = this.conspiracy;
        await this.meetKobold('A night patrol.\nYou are alone.');
        await this.dialogue.say(traitor.name, `A scar on the left cheek. ${fugitive.name}. It has been two years.`);
        await this.struggle();
        await this.dialogue.say('', 'You have got him. In the struggle he has torn a button off your uniform.');
        await this.dialogue.say(fugitive.name, 'So. The scaffold, then?');
        if (fugitive.isBeaten) await this.dialogue.say(fugitive.name, 'I know that uniform. It broke two of my ribs once.');
        if (this.conspiracy.isFugitiveFriendly) await this.dialogue.say(fugitive.name, 'You fed me once, in the cell. Nobody else ever has.');
    }

    async playNextMeeting() {
        const { traitor, fugitive } = this.conspiracy;
        this.conspiracy.dressTraitor('');
        await this.meetKobold(`${this.conspiracy.rollReunion()}.\n\nAnother night patrol. You are alone again,\nwith a new button on your uniform.`);
        await this.dialogue.say(traitor.name, `${fugitive.name}. You again.`);
        await this.struggle();
        await this.dialogue.say('', 'You have got him. And he has got your new button.');
        await this.dialogue.say(fugitive.name, 'We can do this every night, guard. Do you have nothing better to offer me?');
    }

    async meetKobold(captionText) {
        const { traitor, fugitive } = this.conspiracy;
        await this.changePlace(captionText, () => {
            this.street = this.enterStreet(true);
            this.traitor = this.addActor(traitor.look, 1180, { isFacingLeft: true });
        });
        await this.traitor.walkTo(780, 130);
        this.soundBoard.play('clank');
        this.street.slideLid(true);
        this.kobold = this.addActor(fugitive.key, this.street.grateX, { metres: fugitive.metres });
        await this.kobold.climbOut();
        this.kobold.exclaim('!', this.styles.gold);
        await this.kobold.startle();
    }

    async struggle() {
        this.soundBoard.play('swing');
        await this.traitor.walkTo(this.street.grateX + 96, 420);
        for (let blow = 0; blow < 3; blow++) {
            this.soundBoard.play('hit');
            this.cameras.main.shake(110, 0.004);
            await Promise.all([this.traitor.lunge(-16), this.kobold.lunge(16)]);
        }
        await this.loseButton();
    }

    async loseButton() {
        const button = this.add.circle(this.traitor.body.x - 14, this.traitor.body.y - 60, 6, this.buttonColor).setStrokeStyle(1, 0xffffff);
        this.stage.add(button);
        this.conspiracy.dressTraitor('Unbuttoned');
        this.traitor.wear(this.conspiracy.traitor.look);
        this.soundBoard.play('coin');
        this.tweens.add({ targets: button, x: this.kobold.body.x + 24, duration: 620 });
        await this.traitor.animate({ targets: button, y: button.y - 70, duration: 280, yoyo: true, ease: 'Quad.easeOut' });
        await this.traitor.animate({ targets: button, scale: 0, delay: 500, duration: 200 });
    }

    chooseFate() {
        return this.dialogue.choose('Nobody has seen you.', [
            { key: 'deal', label: 'Offer him a deal' },
            { key: 'arrest', label: 'Arrest him' }
        ]);
    }

    async playArrest() {
        const { traitor, fugitive } = this.conspiracy;
        await this.dialogue.say(traitor.name, `${fugitive.name}, you are under arrest. Walk.`);
        await this.changePlace('The way to the guardhouse.', () => {
            this.alley = this.enterAlley();
            this.traitor = this.addActor(traitor.look, -150);
            this.kobold = this.addActor(fugitive.key, -80, { metres: fugitive.metres });
            this.alley.spreadDarkness();
        });
        await this.walkTogether(300);
        await this.dialogue.say(fugitive.name, 'It gets dark further on, guard.');
        await this.dialogue.say(traitor.name, 'Keep walking.');
        await this.walkTogether(640);
        await this.playEscape();
    }

    walkTogether(x) {
        return Promise.all([this.traitor.walkTo(x - 70, this.escortSpeed), this.kobold.walkTo(x, this.escortSpeed)]);
    }

    async playEscape() {
        const { traitor, fugitive } = this.conspiracy;
        this.kobold.face(true);
        this.soundBoard.play('bite');
        this.traitor.flash(0xff5a4a);
        this.traitor.exclaim('!', this.styles.red);
        await Promise.all([this.kobold.lunge(-22), this.traitor.startle()]);
        const flight = this.kobold.walkTo(1380, 460);
        await this.wait(350);
        await this.traitor.walkTo(820, 260);
        await flight;
        this.soundBoard.play('laugh');
        await this.alley.blinkEyes(1130, 408);
        await this.dialogue.say(traitor.name, `He has bitten me! Stop! ${fugitive.name}!`);
        await this.dialogue.say('', 'Only quick footsteps in the dark, and then not even those. It is better not to tell Heniek.');
    }

    async playDeal() {
        const { traitor, fugitive } = this.conspiracy;
        await this.dialogue.say(traitor.name, 'Haselbach, the merchant. Kill him today, and I have never seen you.');
        await this.kobold.nod();
        await this.dialogue.say(fugitive.name, 'You are worse than me, guard. I like that.');
        this.kobold.wear(`${fugitive.key}Armed`);
        await this.kobold.walkTo(this.street.grateX - 420, 300);
        await this.kobold.walkTo(-90, 300);
        await this.dialogue.say('', 'Only later do you notice that you cannot find the button.');
    }
}
