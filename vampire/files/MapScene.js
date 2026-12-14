class MapScene extends Phaser.Scene {
    constructor() {
        super('MapScene');
        this.styles = new TextStyles();
        this.cityMap = new CityMap();
        this.characterCatalog = new CharacterCatalog();
        this.chipCatalog = new ChipCatalog();
        this.tokenSize = 38;
        this.tokenLift = 25;
        this.tokenSpacing = 27;
    }

    preload() {
        this.load.image('map', 'resources/map.png');
        this.load.image('guard-small', 'resources/chips/zombie.png');
        this.characterCatalog.preloadSmall(this);
        this.characterCatalog.preloadTokens(this);
        this.chipCatalog.preload(this);
    }

    create() {
        if (!this.registry.has('hunt')) {
            this.registry.set('hunt', this.createHunt());
        }
        this.hunt = this.registry.get('hunt');
        this.mapView = new MapView(this, this.cityMap, {
            onCity: key => this.chooseCity(key),
            onHover: key => this.showHint(key)
        });
        this.tokens = this.hunt.hunters.map(hunter => ({ hunter: hunter, token: new MapToken(this, hunter.key, this.tokenSize, () => this.select(hunter)) }));
        this.vampireToken = new MapToken(this, 'vampire', this.tokenSize + 8, null);
        this.panel = new HuntPanel(this, this.hunt, hunter => this.select(hunter), () => this.onMainButton());
        this.hint = this.add.text(490, 694, '', { ...this.styles.make(16, '#ffffff'), backgroundColor: '#150a0e', padding: { x: 10, y: 4 } }).setOrigin(0.5).setDepth(8);
        this.beginPlanning(false);
    }

    createHunt() {
        const hunters = this.characterCatalog.hunters.map(profile => new Combatant(profile));
        return new Hunt(this.cityMap, hunters, new Combatant(this.characterCatalog.vampire), Math.random);
    }

    beginPlanning(animated) {
        const movers = this.hunt.movers();
        const lured = movers.filter(hunter => this.hunt.isLured(hunter));
        this.destinations = Object.fromEntries(lured.map(hunter => [hunter.key, this.hunt.defaultDestination(hunter)]));
        this.selected = movers.find(hunter => !lured.includes(hunter)) || movers[0] || null;
        this.refresh(animated);
    }

    cityOf(hunter) {
        return this.destinations[hunter.key] || this.hunt.hunterAt(hunter);
    }

    select(hunter) {
        if (this.hunt.movers().includes(hunter)) {
            this.selected = hunter;
            this.refresh(false);
        }
    }

    chooseCity(cityKey) {
        if (!this.selected || !this.hunt.destinationsFor(this.selected).includes(cityKey)) {
            return;
        }
        this.destinations[this.selected.key] = cityKey;
        this.selected = this.hunt.movers().find(hunter => !(hunter.key in this.destinations)) || this.selected;
        this.refresh(true);
    }

    refresh(animated) {
        this.mapView.showState(this.hunt);
        this.mapView.showMoves(this.selected ? this.hunt.destinationsFor(this.selected) : []);
        this.placeTokens(animated);
        this.placeVampire();
        this.panel.refresh(this.selected, hunter => this.cityOf(hunter));
        this.refreshButton();
        this.showHint(null);
    }

    placeTokens(animated) {
        for (const { hunter, token } of this.tokens) {
            const city = this.cityMap.find(this.cityOf(hunter));
            const company = this.hunt.livingHunters().filter(other => this.cityOf(other) === city.key);
            const shift = (company.indexOf(hunter) - (company.length - 1) / 2) * this.tokenSpacing;
            token.place(city.x + shift, city.y - this.tokenLift, animated);
            token.setVisible(hunter.isAlive()).setJailed(this.hunt.inJail(hunter));
            token.setSelected(hunter === this.selected);
        }
    }

    placeVampire() {
        const isMet = this.hunt.encounter !== null && this.hunt.encounter.kind === 'vampire';
        const isExposed = isMet || this.hunt.phase === 'over';
        const isRevealed = this.registry.get('revealVampire') === true;
        const city = this.cityMap.find(this.hunt.vampireCity);
        this.vampireToken.place(city.x, city.y + this.tokenLift + 4, false);
        this.vampireToken.setVisible(isExposed || isRevealed).setAlpha(isExposed ? 1 : 0.6);
    }

    refreshButton() {
        const labels = { moving: 'End turn', fighting: 'To the fight!', fleeing: 'Confirm the escape', over: 'New game' };
        const isReady = this.hunt.phase !== 'fleeing' || this.hunt.movers().every(hunter => hunter.key in this.destinations);
        this.panel.button.setLabel(labels[this.hunt.phase]).setEnabled(isReady);
    }

    onMainButton() {
        if (this.hunt.phase === 'over') {
            this.registry.set('hunt', this.createHunt());
            this.scene.restart();
        } else if (this.hunt.phase === 'fighting') {
            this.registry.set('fightSetup', this.hunt.encounter.kind === 'guard' ? new GuardSetup(this.hunt) : new EncounterSetup(this.hunt));
            this.scene.start('FightScene');
        } else {
            const submit = this.hunt.phase === 'moving' ? 'submitMoves' : 'submitFlight';
            this.hunt[submit](this.destinations);
            this.beginPlanning(true);
        }
    }

    showHint(cityKey) {
        this.hint.setText(cityKey ? this.describeCity(cityKey) : this.describePhase());
    }

    describePhase() {
        if (this.hunt.phase === 'over') {
            return this.hunt.journal[this.hunt.journal.length - 1].text;
        }
        if (this.hunt.phase === 'fighting') {
            const enemy = this.hunt.encounter.kind === 'guard' ? 'A zombie guards' : 'The vampire is in';
            return `${enemy} ${this.hunt.cityName(this.hunt.encounter.city)}!`;
        }
        if (!this.selected) {
            return 'Nobody can move this turn.';
        }
        if (this.hunt.isLured(this.selected)) {
            return `${this.selected.name} must follow the false trail to ${this.hunt.cityName(this.hunt.plot.city)}.`;
        }
        const verb = this.hunt.phase === 'fleeing' ? 'fled. Choose a city 1 road away' : 'can move to a ringed city, or stay';
        return `${this.selected.name} ${verb}.`;
    }

    describeCity(cityKey) {
        const facts = [`${this.hunt.cityName(cityKey)}, ${this.cityMap.regionName(cityKey)}`];
        if (cityKey in this.hunt.knownVictims) {
            facts.push(`victim on turn ${this.hunt.knownVictims[cityKey]}`);
        }
        if (this.hunt.knownGuards.has(cityKey)) {
            facts.push('guarded by a zombie');
        }
        const age = this.hunt.turn - this.hunt.sightings[cityKey];
        if (age <= this.hunt.trailMemory) {
            facts.push(age === 0 ? 'the vampire was here this turn' : `the vampire was here ${age} ${age === 1 ? 'turn' : 'turns'} ago`);
        }
        return facts.join('. ');
    }
}
