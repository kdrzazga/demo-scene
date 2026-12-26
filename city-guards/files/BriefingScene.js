class BriefingScene extends StoryScene {
    constructor() {
        super('BriefingScene');
        this.guardPlaces = [500, 400, 300, 200];
        this.heniekPlace = 720;
        this.acts = {
            sew: () => this.sewButton(),
            steal: () => this.stealButton(),
            laugh: () => this.laughOff(),
            silent: () => this.sayNothing()
        };
    }

    create() {
        this.prepareStory();
        this.caseFile = this.registry.get('caseFile');
        this.conspiracy = this.registry.get('conspiracy');
        this.narrator = new BattleNarrator();
        this.diceView = new DiceView(this, 930, 250);
        this.playStory();
    }

    async playStory() {
        await this.changePlace('The guardhouse.\nCommandant Heniek has called everyone.', () => this.buildGuardhouse());
        await this.dialogue.say('Commandant Heniek', 'Haselbach is dead! The richest man in the town! And look at you. Is this a guard or a circus?');
        await this.inspectUniforms();
        await this.offerAct();
        await this.giveOrders();
        this.scene.start('SewerScene', { isNewTrip: true });
    }

    buildGuardhouse() {
        const { traitor, guards } = this.conspiracy;
        this.enterGuardhouse();
        const line = [traitor, ...guards.filter(guard => guard !== traitor)];
        this.actors = new Map(line.map((guard, index) => [guard, this.addActor(guard.look, this.guardPlaces[index])]));
        this.heniek = this.addActor('heniek', this.heniekPlace, { metres: 1.8, isFacingLeft: true });
    }

    async inspectUniforms() {
        const { rolls, stained, changes } = this.conspiracy.rollUniforms();
        for (const { guard, natural } of rolls) {
            await this.rollDie({ title: `${guard.name}'s uniform`, sides: 6, rolls: [natural], natural, verdict: this.uniformVerdict(guard, stained), isGood: false });
        }
        this.diceView.clear();
        const { traitor } = this.conspiracy;
        await this.heniek.walkTo(this.guardPlaces[0] + 110, 200);
        await this.heniek.startle();
        await this.dialogue.say('Commandant Heniek', `${traitor.name}! Where is your button? Do you think buttons grow on trees?`);
        for (const guard of stained) {
            await this.dialogue.say('Commandant Heniek', `And you, ${guard.name}! What is that stain? Soup? Tell me it is soup!`);
        }
        await this.showChanges(changes);
    }

    uniformVerdict(guard, stained) {
        if (guard === this.conspiracy.traitor) return 'A button is missing!';
        return stained.includes(guard) ? 'A stain!' : 'Good enough';
    }

    async rollDie(details) {
        this.soundBoard.play('dice');
        await this.diceView.show(details, duration => this.wait(duration));
        await this.wait(700);
    }

    async rollCheck(title, check) {
        await this.rollDie({ title, rolls: check.rolls, natural: check.natural, verdict: this.narrator.checkRoll(check), isGood: check.isSuccess });
        await this.wait(600);
        this.diceView.clear();
    }

    async showChanges(changes) {
        if (changes.length === 0) return;
        changes.forEach(({ guard, amount, mood }) =>
            this.actors.get(guard).exclaim(mood, amount > 0 ? this.styles.red : this.styles.green));
        await this.wait(1300);
    }

    async offerAct() {
        const { stealButton, laughOff } = this.conspiracy.difficulties;
        const act = await this.dialogue.choose('Everybody has heard about the button. What do you do?', [
            { key: 'sew', label: 'Sew on another one' },
            { key: 'steal', label: `Steal one (Sleight of Hand ${stealButton})` },
            { key: 'laugh', label: `Laugh it off (Deception ${laughOff})` },
            { key: 'silent', label: 'Say nothing' }
        ]);
        await this.acts[act]();
    }

    showUniform(guard) {
        this.actors.get(guard).wear(guard.look);
    }

    async sewButton() {
        const { changes } = this.conspiracy.sewButton();
        this.showUniform(this.conspiracy.traitor);
        await this.dialogue.say('', `The new button does not quite match. Only ${this.conspiracy.sharpestColleague().name} looks at it for too long.`);
        await this.showChanges(changes);
    }

    async stealButton() {
        const victimKey = await this.dialogue.choose('Whose button?', this.conspiracy.colleagues().map(({ key, name }) => ({ key, label: name })));
        const victim = this.conspiracy.guards.find(guard => guard.key === victimKey);
        const { check, changes } = this.conspiracy.stealButton(victim);
        await this.rollCheck('Sleight of Hand', check);
        [this.conspiracy.traitor, victim].forEach(guard => this.showUniform(guard));
        await this.dialogue.say(check.isSuccess ? '' : victim.name, check.isSuccess
            ? `Now ${victim.name} has a button missing too, and has not noticed yet.`
            : 'What are you doing with my uniform?');
        await this.showChanges(changes);
    }

    async laughOff() {
        const { check, changes } = this.conspiracy.laughOff();
        await this.dialogue.say(this.conspiracy.traitor.name, 'I sold it, commandant. On our pay, one has to eat.');
        await this.rollCheck('Deception', check);
        await this.dialogue.say('', check.isSuccess ? 'Everyone laughs. Even Heniek, a little.' : 'Nobody laughs.');
        await this.showChanges(changes);
    }

    async sayNothing() {
        await this.dialogue.say(this.conspiracy.traitor.name, '...');
    }

    async giveOrders() {
        const { fugitive } = this.conspiracy;
        await this.dialogue.say('Commandant Heniek', `Now listen. It was a kobold with a scar on the left cheek. You know him: ${fugitive.name}, ${fugitive.metres.toFixed(2)} m tall.`);
        await this.dialogue.say('Commandant Heniek', 'Go down there and kill everything until you find him. If you are not sure whether it is him, kill him anyway.');
        if (this.caseFile.hasChased) {
            await this.dialogue.say('Commandant Heniek', 'And the blacksmith has left you an amulet. For running after him, that day with Zuza.');
        }
        for (const actor of [...this.actors.values()].reverse()) actor.walkTo(-120, 260);
        await this.wait(1900);
    }
}
