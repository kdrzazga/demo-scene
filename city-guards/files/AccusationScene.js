class AccusationScene extends StoryScene {
    constructor() {
        super('AccusationScene');
        this.floorTop = 230;
        this.colleaguePlaces = [380, 280, 180];
        this.traitorPlace = 580;
        this.koboldPlace = 860;
        this.buttonColor = 0xffd04a;
    }

    create(data) {
        this.prepareStory();
        this.isKoboldAlive = Boolean(data.isKoboldAlive);
        this.isSilenced = false;
        this.conspiracy = this.registry.get('conspiracy');
        this.verdict = new Verdict(this.conspiracy, this.registry.get('caseFile'), this.isKoboldAlive);
        this.registry.set('verdict', this.verdict);
        this.narrator = new BattleNarrator();
        this.enterSewer('hideout');
        this.diceView = new DiceView(this, 1060, 230);
        this.playStory();
    }

    async playStory() {
        await this.changePlace(this.isKoboldAlive ? 'The hideout.\nSuddenly it is very quiet.' : 'The others catch up with you.', () => this.placeEveryone());
        await (this.isKoboldAlive ? this.playAccusation() : this.playSearchOfBody());
        this.scene.start(...await this.decide());
    }

    placeEveryone() {
        const { traitor, fugitive } = this.conspiracy;
        this.colleagues = new Map(this.conspiracy.colleagues().map((guard, index) =>
            [guard, this.addActor(guard.look, this.colleaguePlaces[index])]));
        this.traitor = traitor.isAlive() ? this.addActor(traitor.look, this.traitorPlace) : null;
        this.kobold = this.addActor(fugitive.key, this.koboldPlace, { metres: fugitive.metres, isFacingLeft: true });
        if (!this.isKoboldAlive) this.kobold.lieDown();
    }

    async playAccusation() {
        const { fugitive, traitor } = this.conspiracy;
        this.ambience.start('tension');
        await this.kobold.startle();
        await this.dialogue.say(fugitive.name, 'Wait! Wait! Haselbach was not my idea. A guard hired me!');
        if (this.canPersuade() && await this.persuadeKobold()) {
            this.isSilenced = true;
            return;
        }
        await this.showButton(this.koboldPlace - 40, 90);
        await this.dialogue.say(fugitive.name, `${traitor.name}! I tore this button off his uniform myself!`);
    }

    canPersuade() {
        return this.conspiracy.isFugitiveFriendly && this.traitor !== null && this.colleagues.size > 0;
    }

    async persuadeKobold() {
        const { fugitive, traitor, difficulties } = this.conspiracy;
        await this.dialogue.say('', `${fugitive.name} looks at you and hesitates. He has not forgotten the food.`);
        const choice = await this.dialogue.choose('He has not said a name yet.', [
            { key: 'whisper', label: `Whisper to him (Deception ${difficulties.persuade})` },
            { key: 'wait', label: 'Let him speak' }
        ]);
        if (choice === 'wait') return false;
        await this.traitor.walkTo(this.koboldPlace - 90, 200);
        const { check } = this.conspiracy.persuadeFugitive();
        await this.showCheck(`${traitor.name} whispers`, check);
        this.diceView.clear();
        await this.dialogue.say(fugitive.name, check.isSuccess
            ? 'A guard, yes... I never saw his face. It was dark.'
            : 'Why are you whispering? Say it out loud!');
        await this.traitor.walkTo(this.traitorPlace, 200);
        this.traitor.face(false);
        return check.isSuccess;
    }

    async showCheck(title, check) {
        this.soundBoard.play('dice');
        await this.diceView.show({
            title, rolls: check.rolls, natural: check.natural, verdict: this.narrator.checkRoll(check), isGood: check.isSuccess
        }, duration => this.wait(duration));
        await this.wait(900);
    }

    async playSearchOfBody() {
        const { fugitive } = this.conspiracy;
        const [[finder, actor]] = this.colleagues;
        this.ambience.start('tension');
        await this.dialogue.say(finder.name, `${fugitive.name}. Dead. And you were here first, alone.`);
        await actor.walkTo(this.koboldPlace - 90, 200);
        await this.showButton(this.koboldPlace - 60, 40);
        await this.dialogue.say(finder.name, 'What does a kobold want with a button from our uniform?');
        await actor.walkTo(this.colleaguePlaces[0], 200);
        actor.face(false);
    }

    async showButton(x, height) {
        const button = this.add.circle(x, this.footLine - height, 7, this.buttonColor).setStrokeStyle(1, 0xffffff).setScale(0);
        this.stage.add(button);
        this.soundBoard.play('coin');
        await new Promise(resolve => this.tweens.add({ targets: button, scale: 1.5, duration: 350, ease: 'Back.easeOut', onComplete: resolve }));
    }

    async decide() {
        if (!this.traitor) return this.decideAboutTheDead();
        if (this.colleagues.size === 0) return this.silenceKobold();
        if (this.isSilenced) return ['EndingScene', { endingKey: 'caseClosed' }];
        await this.dialogue.say('', 'Everyone turns to you.');
        const replyKey = await this.dialogue.choose('What do you say?', this.verdict.availableReplies());
        if (replyKey === 'confess') return this.confess();
        if (replyKey === 'strike') await this.strikeKobold();
        await this.playVotes(replyKey);
        const ending = this.verdict.ending();
        if (ending !== 'guardAgainstGuard') return ['EndingScene', { endingKey: ending }];
        await this.dialogue.say('', 'One believes you and one does not. Both draw their weapons.');
        return ['SquadFightScene'];
    }

    async decideAboutTheDead() {
        const { traitor } = this.conspiracy;
        const [[speaker]] = this.colleagues;
        await this.dialogue.say(speaker.name, `${traitor.name} is lying somewhere back there. He cannot answer.`);
        const choice = await this.dialogue.choose('What do the others do?', [
            { key: 'truthTold', label: 'Tell the town' },
            { key: 'truthHidden', label: 'Keep quiet about it' }
        ]);
        return ['EndingScene', { endingKey: choice }];
    }

    async silenceKobold() {
        const { traitor, fugitive } = this.conspiracy;
        await this.dialogue.say(traitor.name, `Look around, ${fugitive.name}. Who are you telling?`);
        await this.strikeKobold();
        return ['EndingScene', { endingKey: 'noWitnesses' }];
    }

    async confess() {
        await this.dialogue.say(this.conspiracy.traitor.name, 'He is telling the truth. I hired him. Take my sword.');
        return ['EndingScene', { endingKey: 'confession' }];
    }

    async strikeKobold() {
        await this.traitor.walkTo(this.koboldPlace - 70, 420);
        this.soundBoard.play('swing');
        await this.traitor.lunge(30);
        this.soundBoard.play('death');
        this.kobold.lieDown();
        await this.wait(700);
        this.traitor.face(true);
    }

    async playVotes(replyKey) {
        if (replyKey !== 'strike') await this.dialogue.say(this.conspiracy.traitor.name, this.speechFor(replyKey));
        for (const { guard, check } of this.verdict.vote(replyKey)) await this.playVote(guard, check);
        this.diceView.clear();
        await this.wait(500);
    }

    speechFor(replyKey) {
        return {
            liar: 'He lies to save his skin. What else would he say?',
            anyone: 'Anyone could have lost that button. Look at your own uniforms.',
            zuza: 'You would believe a kobold? After Zuza?'
        }[replyKey];
    }

    async playVote(guard, check) {
        await this.showCheck(`Does ${guard.name} believe you?`, check);
        const actor = this.colleagues.get(guard);
        actor.exclaim(check.isSuccess ? 'believes you' : 'does not', check.isSuccess ? this.styles.green : this.styles.red);
        await (check.isSuccess ? actor.nod() : actor.startle());
        await this.wait(900);
    }
}
