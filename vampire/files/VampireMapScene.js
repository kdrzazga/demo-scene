class VampireMapScene extends MapScene {
    constructor() {
        super('VampireMapScene');
        this.plotNames = { 'false-trail': 'False trail', 'corrupt-mayor': 'Corrupt mayor', 'thief': 'Thief' };
        this.plotLabels = { 'false-trail': 'Trail', 'corrupt-mayor': 'Mayor', 'thief': 'Thief' };
    }

    create() {
        this.plotKind = null;
        this.leavesGuard = false;
        super.create();
    }

    createPanel() {
        const panel = super.createPanel();
        panel.journalBottom = 540;
        this.trailButton = new Button(this, 1038, 566, 88, '', () => this.togglePlot('false-trail'));
        this.mayorButton = new Button(this, 1130, 566, 88, '', () => this.togglePlot('corrupt-mayor'));
        this.thiefButton = new Button(this, 1222, 566, 88, '', () => this.togglePlot('thief'));
        this.thiefButton.setVisible(this.hunt.thiefTurns.length > 0);
        this.feedButton = new Button(this, 1061, 618, 134, 'Feed here', () => this.submit(() => this.hunt.submitVampireTurn({ feeds: true })));
        this.guardButton = new Button(this, 1199, 618, 134, '', () => this.toggleGuard());
        return panel;
    }

    beginPlanning(animated) {
        this.destinations = {};
        this.selected = null;
        this.destination = null;
        this.plotKind = null;
        this.leavesGuard = false;
        this.refresh(animated);
    }

    togglePlot(kind) {
        this.plotKind = this.plotKind === kind ? null : kind;
        this.selected = null;
        this.refresh(false);
    }

    toggleGuard() {
        this.leavesGuard = !this.leavesGuard;
        this.refresh(false);
    }

    select(hunter) {
        if (!this.plotKind || !this.hunt.canPlot(this.plotKind, hunter)) {
            return;
        }
        if (this.plotKind !== 'false-trail') {
            this.startPlot({ kind: this.plotKind, hunterKey: hunter.key });
        } else {
            this.selected = hunter;
            this.refresh(false);
        }
    }

    startPlot(plot) {
        this.hunt.startPlot(plot);
        this.plotKind = null;
        this.selected = null;
        this.refresh(false);
    }

    availableCities() {
        if (this.hunt.phase === 'lair') {
            return this.hunt.lairs();
        }
        if (this.hunt.phase === 'retreating') {
            return this.hunt.retreatOptions();
        }
        if (this.hunt.phase !== 'vampire') {
            return [];
        }
        if (this.plotKind) {
            return this.selected ? this.hunt.lureCities(this.selected) : [];
        }
        return this.hunt.isNight() ? this.hunt.vampireMoves() : [];
    }

    chooseCity(cityKey) {
        if (!this.availableCities().includes(cityKey)) {
            return;
        }
        if (this.selected) {
            this.startPlot({ kind: this.plotKind, hunterKey: this.selected.key, city: cityKey });
            return;
        }
        this.destination = cityKey;
        this.leavesGuard = this.leavesGuard && this.canLeaveGuard();
        this.refresh(false);
    }

    vampireSpot() {
        return this.destination || this.hunt.vampireCity;
    }

    isLeaving() {
        return this.destination !== null && this.destination !== this.hunt.vampireCity;
    }

    canLeaveGuard() {
        return this.hunt.phase === 'vampire' && this.hunt.isNight() && this.isLeaving() && this.hunt.canLeaveGuard();
    }

    refresh(animated) {
        super.refresh(animated);
        this.mapView.showMoves(this.availableCities());
        this.refreshActions();
    }

    placeTokens(animated) {
        super.placeTokens(animated);
        for (const { hunter, token } of this.tokens) {
            token.setVisible(hunter.isAlive() && this.hunt.seesHunter(hunter));
        }
    }

    placeVampire() {
        const spot = this.vampireSpot();
        this.vampireToken.setVisible(spot !== null);
        if (spot !== null) {
            const city = this.cityMap.find(spot);
            this.vampireToken.place(city.x, city.y + this.tokenLift + 4, false);
        }
    }

    refreshActions() {
        const isMyTurn = this.hunt.phase === 'vampire';
        for (const [kind, button] of [['false-trail', this.trailButton], ['corrupt-mayor', this.mayorButton], ['thief', this.thiefButton]]) {
            const isPossible = isMyTurn && this.hunt.livingHunters().some(hunter => this.hunt.canPlot(kind, hunter));
            button.setLabel(this.plotKind === kind ? 'Cancel' : this.plotLabels[kind]).setEnabled(isPossible);
        }
        this.feedButton.setEnabled(isMyTurn && !this.isLeaving() && this.hunt.vampireCanFeed());
        this.guardButton.setLabel(this.leavesGuard ? 'Zombie: stays' : 'Zombie: comes').setEnabled(this.canLeaveGuard());
    }

    refreshButton() {
        const labels = { lair: 'Choose a lair', retreating: 'Choose where to flee', fighting: 'To the fight!', over: 'New game' };
        const needsCity = ['lair', 'retreating'].includes(this.hunt.phase);
        const label = needsCity && this.destination ? `Go to ${this.hunt.cityName(this.destination)}` : labels[this.hunt.phase] || this.turnLabel();
        this.panel.button.setLabel(label).setEnabled(!needsCity || this.destination !== null);
    }

    turnLabel() {
        if (!this.hunt.isNight()) {
            return 'Sleep';
        }
        if (!this.isLeaving()) {
            return 'Stay here';
        }
        const verb = this.hunt.huntersIn(this.destination).length > 0 ? 'Attack in' : 'Go to';
        return `${verb} ${this.hunt.cityName(this.destination)}`;
    }

    submit(action) {
        action();
        this.beginPlanning(true);
    }

    onMainButton() {
        const actions = {
            lair: () => this.submit(() => this.hunt.submitLair(this.destination)),
            retreating: () => this.submit(() => this.hunt.submitRetreat(this.destination)),
            vampire: () => this.submit(() => this.hunt.submitVampireTurn({ feeds: false, city: this.vampireSpot(), leavesGuard: this.leavesGuard })),
            fighting: () => this.startFight(),
            over: () => this.scene.start('TitleScene')
        };
        actions[this.hunt.phase]();
    }

    describePhase() {
        if (this.plotKind) {
            return this.describePlot();
        }
        if (this.hunt.phase === 'vampire') {
            const range = this.hunt.vampireSightRange();
            const sight = range === Infinity ? 'You see every hunter.' : `You see hunters up to ${range} ${range === 1 ? 'road' : 'roads'} away.`;
            return this.hunt.isNight() ? `Night. Go to a ringed city, stay, or feed where you are. ${sight}` : `Day. You must sleep, but you can still plot. ${sight}`;
        }
        const hints = {
            lair: `Choose your lair: one of the ringed cities, at least ${this.hunt.startDistance} roads from every hunter.`,
            retreating: 'The fight is over. Choose a city 1 or 2 roads away.',
            fighting: 'The hunters are upon you!'
        };
        return hints[this.hunt.phase] || super.describePhase();
    }

    describePlot() {
        const name = this.plotNames[this.plotKind];
        if (this.selected) {
            return `${name}: choose a ringed city. ${this.selected.name} will have to hurry there.`;
        }
        const victims = this.hunt.livingHunters().filter(hunter => this.hunt.canPlot(this.plotKind, hunter)).map(hunter => hunter.name);
        const effect = this.plotKind === 'thief' ? ' The thief steals a silver bullet, crucifix, holy water or peg for good.' : '';
        return `${name}: click a hunter (${victims.join(', ')}).${effect}`;
    }
}
