class InterrogationScene extends StoryScene {
    constructor() {
        super('InterrogationScene');
        this.guardPlaces = { teksasu: 210, elandor: 300, olaf: 390, jerzy: 480 };
        this.suspectPlaces = { andrzej: 800, maciek: 1060 };
        this.notesTop = 60;
        this.moves = {
            ask: suspect => this.playQuestion(suspect, this.interrogation.ask(suspect), 'Insight'),
            threaten: suspect => this.playQuestion(suspect, this.interrogation.threaten(suspect), 'Intimidation'),
            food: suspect => this.playFood(suspect),
            force: suspect => this.playForce(suspect)
        };
    }

    create() {
        this.prepareStory();
        this.caseFile = this.registry.get('caseFile');
        this.interrogation = new Interrogation(this.caseFile, new GuardCatalog().createSquad(), new Dice());
        this.narrator = new BattleNarrator();
        this.diceView = new DiceView(this, 640, 190);
        this.playStory();
    }

    async playStory() {
        await this.playBriefing();
        await this.changePlace('The cell.\nYou have half an hour before Zuza comes.', () => this.buildCell());
        await this.introduceSuspects();
        while (!this.interrogation.isOver() && await this.playMove());
        await this.dialogue.say('Commandant Heniek', this.interrogation.isOver() ? 'Time is up! Zuza is here. Bring them both.' : 'Done already? Good. Zuza is here. Bring them both.');
        this.scene.start('ZuzaScene');
    }

    async playBriefing() {
        let heniek;
        await this.changePlace('The guardhouse, the next day.\nCommandant Heniek has called your squad.', () => {
            this.enterGuardhouse();
            this.placeGuards();
            heniek = this.addActor('heniek', 1340, { metres: 1.8, isFacingLeft: true });
        });
        await heniek.walkTo(700, 190);
        const say = text => this.dialogue.say('Commandant Heniek', text);
        await say('Somebody tried to kill the blacksmith\'s daughter. Cross-eyed Zuza. Last night, at the sewer grate, with a knife.');
        await say('It was a kobold. Red skin, a few scales, a scar on the left cheek. He cut her left hand, and she got away.');
        await heniek.startle();
        await say('Marcin\'s squad has arrested two of them. TWO! Both red, and both with a scar. One is Andrzej and the other is Maciek.');
        await say('Find out which one it was. Zuza comes in half an hour, and the judge right after her. How you ask them is your business.');
    }

    placeGuards() {
        this.guards = Object.fromEntries(Object.entries(this.guardPlaces).map(([look, x]) => [look, this.addActor(look, x)]));
    }

    buildCell() {
        this.enterCell();
        this.placeGuards();
        this.suspects = {};
        this.noteTexts = {};
        for (const { key, metres } of this.caseFile.suspects) {
            const x = this.suspectPlaces[key];
            this.suspects[key] = this.addActor(key, x, { metres, isFacingLeft: true });
            this.noteTexts[key] = this.add.text(x - 110, this.notesTop, '', this.styles.make(15, this.styles.pale, {
                wordWrap: { width: 235 }, lineSpacing: 4, stroke: '#120c08', strokeThickness: 3
            }));
            this.stage.add(this.noteTexts[key]);
        }
        this.showNotes();
    }

    showNotes() {
        for (const { key, name, metres } of this.caseFile.suspects) {
            this.noteTexts[key].setText([`${name}, ${metres.toFixed(2)} m`, ...this.interrogation.notes[key].map(note => `- ${note}`)]);
        }
    }

    async introduceSuspects() {
        await this.dialogue.say('Andrzej', 'It was him.');
        await this.dialogue.say('Maciek', 'It was him.');
    }

    async playMove() {
        const suspects = this.caseFile.suspects.map(({ key, name }) => ({ key, label: `Question ${name}` }));
        const scars = this.interrogation.hasComparedScars ? [] : [{ key: 'scars', label: 'Compare the scars' }];
        const choice = await this.dialogue.choose(`${this.interrogation.minutesLeft()} minutes left. Each move takes 5.`,
            [...suspects, ...scars, { key: 'stop', label: 'That is enough' }]);
        if (choice === 'stop') return false;
        if (choice === 'scars') await this.playScars();
        else await this.questionSuspect(this.caseFile.suspect(choice));
        return true;
    }

    async questionSuspect(suspect) {
        const { interrogation } = this;
        const describe = skill => `${interrogation.bestAt(skill).name}, +${interrogation.bestAt(skill).skills[skill]}`;
        const questions = interrogation.hasMoreToTell(suspect) ? [
            { key: 'ask', label: `Ask calmly (${describe('insight')})` },
            { key: 'threaten', label: `Threaten him (${describe('intimidation')})` }
        ] : [];
        const move = await this.dialogue.choose(questions.length > 0 ? `${suspect.name} is waiting.` : `${suspect.name} has told you everything he knows.`, [
            ...questions,
            ...(suspect.isFed ? [] : [{ key: 'food', label: 'Give him something to eat' }]),
            ...(suspect.isBeaten ? [] : [{ key: 'force', label: 'Use force' }]),
            { key: 'back', label: 'Back' }
        ]);
        if (move !== 'back') await this.moves[move](suspect);
        this.showNotes();
    }

    async approach(guardLook, suspect) {
        await this.guards[guardLook].walkTo(this.suspectPlaces[suspect.key] - 105, 330);
    }

    async stepBack(guardLook) {
        await this.guards[guardLook].walkTo(this.guardPlaces[guardLook], 330);
        this.guards[guardLook].face(false);
    }

    async playQuestion(suspect, { guard, check, answer }, skillName) {
        await this.approach(guard.look, suspect);
        await this.dialogue.say(guard.name, skillName === 'Insight'
            ? `Easy, ${suspect.name}. Tell me about Wednesday evening.`
            : `The scaffold is outside, ${suspect.name}. Talk, or we go and look at it.`);
        await this.rollCheck(`${guard.name}, ${skillName}`, check);
        if (answer) await this.dialogue.say(suspect.name, answer.text);
        else await this.dialogue.say('', `${suspect.name} looks at the floor and says nothing.`);
        await this.stepBack(guard.look);
    }

    async rollCheck(title, check) {
        this.soundBoard.play('dice');
        await this.diceView.show({
            title, rolls: check.rolls, natural: check.natural, verdict: this.narrator.checkRoll(check), isGood: check.isSuccess
        }, duration => this.wait(duration));
        await this.wait(1100);
        this.diceView.clear();
    }

    async playFood(suspect) {
        const thanks = this.interrogation.offerFood(suspect);
        await this.approach('elandor', suspect);
        await this.suspects[suspect.key].nod();
        await this.dialogue.say(suspect.name, thanks);
        await this.dialogue.say('', suspect.isBeaten
            ? `${suspect.name} eats, but keeps an eye on your hands.`
            : `${suspect.name} will talk more easily now. He will remember this.`);
        await this.stepBack('elandor');
    }

    async playForce(suspect) {
        const confession = this.interrogation.useForce(suspect);
        await this.approach('olaf', suspect);
        await this.fade(this.curtain, 1);
        for (let blow = 0; blow < 2; blow++) {
            this.soundBoard.play('hit');
            this.cameras.main.shake(120, 0.005);
            await this.wait(450);
        }
        await this.fade(this.curtain, 0);
        await this.dialogue.say(suspect.name, confession.text);
        await this.dialogue.say('Jerzy', 'He would say that about anything now. And he will remember our faces.');
        await this.stepBack('olaf');
    }

    async playScars() {
        this.interrogation.compareScars();
        this.showNotes();
        await Promise.all(Object.values(this.suspects).map(actor => actor.startle()));
        await this.dialogue.say('Elandor', 'Zuza spoke of a big scar on the left cheek. Andrzej\'s is bigger. Maciek\'s is not exactly small.');
        await this.dialogue.say('Olaf', 'And how well did she see it?');
    }
}
