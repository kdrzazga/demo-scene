class TavernScene extends TavernStage {
    constructor() {
        super('TavernScene');
        this.hirelingKeys = ['zawisza', 'palladyn', 'lump', 'dwarf-sg', 'lovelas', 'kuba', 'goblin-g'];
        this.partySize = 4;
        this.copperFormula = '1d4+2';
        this.platesOnTable = 4;
    }

    create() {
        const catalog = new HeroCatalog();
        this.registry.remove('expedition');
        this.dice = new Dice();
        this.hirelings = this.hirelingKeys.map(key => catalog.create(key));
        this.chosen = [];
        this.coppers = {};
        this.logLines = [];
        this.hasMetDurgin = false;
        this.nextRumour = 0;
        this.createRoom(this.hirelings, this.platesOnTable, this.logLines);
        this.addGuest('durgin', 955, 440);
        this.addGuest('tolek', 1060, 440);
        this.rollCoppers();
        this.offerActions();
    }

    rollCoppers() {
        for (const hero of this.hirelings) {
            this.coppers[hero.key] = this.dice.rollFormula(this.copperFormula);
            this.views.get(hero).floatText(`${this.coppers[hero.key]} cu`, this.styles.gold);
        }
        const purses = this.hirelings.map(hero => `${hero.name} ${this.coppers[hero.key]}`).join(', ');
        this.rollLog.add(`Coppers in their pockets, ${this.copperFormula} each: ${purses}.`);
    }

    offerActions() {
        this.phase = 'choosing';
        this.actionBar.show(`Click the ${this.partySize} mercenaries who will go in.`, [
            { label: 'Read the notice', onClick: () => this.converse(this.dialogues.notice) },
            { label: 'Talk to Durgin and Tolek', onClick: () => this.meetDurgin() },
            { label: 'Talk to the old miners', onClick: () => this.hearRumour() },
            { label: 'Order some food', onClick: () => this.orderFood() },
            {
                label: `Set out (${this.chosen.length} of ${this.partySize})`,
                isSelected: this.chosen.length === this.partySize,
                onClick: () => this.setOut()
            }
        ]);
    }

    clickHero(hero) {
        if (this.phase !== 'choosing') return;
        if (this.chosen.includes(hero)) this.chosen = this.chosen.filter(candidate => candidate !== hero);
        else if (this.chosen.length < this.partySize) this.chosen.push(hero);
        this.soundBoard.play('click');
        this.views.forEach((view, candidate) => view.setTargeted(this.chosen.includes(candidate), this.chosenColor));
        this.offerActions();
    }

    async converse(script) {
        await this.talk(script);
        this.offerActions();
    }

    async meetDurgin() {
        this.hasMetDurgin = true;
        await this.converse(this.dialogues.deal);
    }

    async hearRumour() {
        const rumour = this.dialogues.rumours[this.nextRumour];
        this.nextRumour = (this.nextRumour + 1) % this.dialogues.rumours.length;
        await this.converse(rumour);
    }

    async orderFood() {
        this.rollLog.add('Beer 1 gold, bread 2 silver, meat 3 gold, scrambled eggs 2 gold.');
        await this.converse(this.dialogues.prices);
    }

    async setOut() {
        if (this.chosen.length < this.partySize) {
            this.rollLog.add(`Durgin wants ${this.partySize} people in the mine. The others wait here.`);
            return;
        }
        if (!this.hasMetDurgin) await this.talk(this.dialogues.deal);
        await this.talk(this.dialogues.departure);
        this.registry.set('expedition', this.createExpedition());
        this.scene.start('CastleScene');
    }

    createExpedition() {
        const chosenKeys = this.hirelingKeys.filter(key => this.chosen.some(hero => hero.key === key));
        const reserveKeys = this.hirelingKeys.filter(key => !chosenKeys.includes(key));
        const expedition = new Expedition(this.dice, chosenKeys, 'oldGallery', reserveKeys);
        expedition.emptyPockets(this.coppers);
        expedition.logLines = this.logLines;
        return expedition;
    }
}
