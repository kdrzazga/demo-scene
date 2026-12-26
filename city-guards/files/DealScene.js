class DealScene extends StoryScene {
    constructor() {
        super('DealScene');
        this.guardPlaces = { olaf: 300, elandor: 480, teksasu: 660, jerzy: 840 };
        this.flavours = { olaf: 'an honest face', elandor: 'quick hands', teksasu: 'nobody would think of him', jerzy: 'the best liar' };
        this.buttonColor = 0xffd04a;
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
        await this.playCapture();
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
        const traitorKey = await this.dialogue.choose('Who are you?', this.guards.map(({ key, name }) => ({ key, label: `${name}: ${this.flavours[key]}` })));
        this.conspiracy = new Conspiracy(this.guards, new Dice(), traitorKey, this.caseFile);
        this.registry.set('conspiracy', this.conspiracy);
    }

    async playCapture() {
        const { traitor, fugitive } = this.conspiracy;
        await this.changePlace('A night patrol.\nYou are alone.', () => {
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
        await this.dialogue.say(traitor.name, `A scar on the left cheek. ${fugitive.name}. It has been two years.`);
        await this.struggle();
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
        await this.dialogue.say('', 'You have got him. In the struggle he has torn a button off your uniform.');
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

    async playDeal() {
        const { traitor, fugitive } = this.conspiracy;
        await this.dialogue.say(fugitive.name, 'So. The scaffold, then?');
        if (fugitive.isBeaten) await this.dialogue.say(fugitive.name, 'I know that uniform. It broke two of my ribs once.');
        if (this.conspiracy.isFugitiveFriendly) await this.dialogue.say(fugitive.name, 'You fed me once, in the cell. Nobody else ever has.');
        let choice = null;
        while (choice !== 'deal') {
            choice = await this.dialogue.choose('Nobody has seen you.', [
                { key: 'deal', label: 'Offer him a deal' },
                { key: 'arrest', label: 'Arrest him' }
            ]);
            if (choice === 'arrest') {
                await this.dialogue.say(traitor.name, 'He hangs, Heniek gets a medal, and Haselbach stays rich. No. Not after twenty years.');
            }
        }
        await this.dialogue.say(traitor.name, 'Haselbach, the merchant. Kill him today, and I have never seen you.');
        await this.kobold.nod();
        await this.dialogue.say(fugitive.name, 'You are worse than me, guard. I like that.');
        this.kobold.wear(`${fugitive.key}Armed`);
        await this.kobold.walkTo(this.street.grateX - 420, 300);
        await this.kobold.walkTo(-90, 300);
        await this.dialogue.say('', 'Only later do you notice that you cannot find the button.');
    }
}
