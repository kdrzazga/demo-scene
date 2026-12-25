class ReserveScene extends TavernStage {
    constructor() {
        super('ReserveScene');
        this.platesPerVisit = 10;
    }

    create() {
        this.expedition = this.registry.get('expedition');
        this.expedition.tavernVisits++;
        const visits = this.expedition.tavernVisits;
        this.createRoom(this.expedition.reserves, visits * this.platesPerVisit, this.expedition.logLines);
        this.greet(visits);
    }

    async greet(visits) {
        const scripts = this.dialogues.reserveVisits;
        await this.talk(scripts[Math.min(visits, scripts.length) - 1]);
        this.phase = 'choosing';
        this.views.forEach(view => view.setTargeted(true, this.chosenColor));
        this.actionBar.show('Click the mercenary who goes to the mine.', [
            { label: 'Back to the mine', onClick: () => this.scene.start('EntranceScene') }
        ]);
    }

    clickHero(hero) {
        if (this.phase !== 'choosing') return;
        this.expedition.fetchReserve(hero);
        this.rollLog.add(`${hero.name} puts down the spoon and goes to the mine.`);
        this.scene.start('EntranceScene');
    }
}
