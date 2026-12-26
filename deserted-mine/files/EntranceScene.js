class EntranceScene extends CampScene {
    constructor() {
        super('EntranceScene');
        this.tunnelXs = [600, 780, 960];
        this.tunnelY = 320;
        this.caveX = 1165;
        this.dialogues = new Dialogues();
    }

    create() {
        this.expedition = this.currentExpedition();
        this.names = new EncounterTable(this.expedition.dice);
        this.pick = null;
        this.createStage([], null);
        this.showPlaces();
        if (this.expedition.needsSettling()) this.perform(() => this.playSettlement());
        else this.offerActions();
    }

    showPlaces() {
        const styles = new TextStyles();
        this.add.text(640, 26, 'Mine entrance', styles.make(22, styles.gold)).setOrigin(0.5);
        this.expedition.branchKeys.forEach((key, index) => {
            const isOpen = this.openBranchKeys().includes(key);
            const isClear = this.expedition.isBranchClear(key);
            this.backdrop.addTunnel(this.tunnelXs[index], this.tunnelY);
            if (!isOpen) this.backdrop.addBoards(this.tunnelXs[index], this.tunnelY);
            this.addSign(this.tunnelXs[index], this.names.nameOf(key), isClear ? 'clear' : isOpen ? 'open' : 'closed for now');
        });
        this.backdrop.addUnknownCave(this.caveX, this.tunnelY);
        this.addSign(this.caveX, 'Unknown cave', 'warm air blows out');
    }

    addSign(x, name, state) {
        const styles = new TextStyles();
        this.add.text(x, this.tunnelY - 168, name, styles.make(15, styles.pale, { stroke: '#120c08', strokeThickness: 4 })).setOrigin(0.5, 1);
        this.add.text(x, this.tunnelY - 166, state, styles.make(12, styles.dim, { stroke: '#120c08', strokeThickness: 3 })).setOrigin(0.5, 0);
    }

    openBranchKeys() {
        return this.registry.get('canChooseBranch') ? this.expedition.branchKeys : this.expedition.openBranchKeys();
    }

    offerActions() {
        this.openChoosing();
        const choices = [];
        if (this.expedition.hasVacancy()) {
            choices.push({ label: `Send for a reserve (${this.expedition.reserves.length})`, onClick: () => this.scene.start('ReserveScene') });
        }
        if (!this.expedition.isLost()) {
            choices.push(...this.openBranchKeys().map(key => ({
                label: `Enter the ${this.names.nameOf(key)}`,
                onClick: () => this.enterBranch(key)
            })));
            if (this.expedition.scout()) {
                choices.push({ label: 'Send Kuba to scout', onClick: () => this.perform(() => this.playScouting()) });
            }
            choices.push({ label: 'Go to the unknown cave', onClick: () => this.perform(() => this.playApproach()) });
            choices.push(...this.supplyChoices());
        }
        if (this.expedition.isMineClear()) {
            choices.push({ label: 'Leave with the pay', onClick: () => this.goToEnding('goodOldDays') });
        }
        this.actionBar.show(this.describeSituation(), choices);
    }

    describeSituation() {
        if (this.expedition.isLost()) return 'No mercenary is left here. The reserves are still eating.';
        if (this.expedition.isMineClear()) return 'The mine is clear. Only the unknown cave is left.';
        return 'Click a mercenary to change rows.';
    }

    enterBranch(key) {
        this.expedition.startBranch(key);
        const isNew = this.expedition.branch.goDeeper();
        this.scene.start('ChamberScene', { isArriving: true, isNew });
    }

    async talk(script) {
        const presentKeys = this.expedition.livingHeroes().map(hero => hero.key);
        await new DialogueBox(this).play(this.dialogues.linesFor(script, presentKeys));
    }

    async playSettlement() {
        this.rollLog.add('The whole mine is clear.');
        if (!this.expedition.isDurginAlive()) return this.playPayment(this.dialogues.tolekPays);
        if (this.expedition.vialCount() === 0) return this.playPayment(this.dialogues.noVials);
        await this.talk(this.dialogues.vialOffer);
        this.offerSale();
        return true;
    }

    async playPayment(script) {
        await this.talk(script);
        this.expedition.receiveWages(this.expedition.wages);
        this.rollLog.add(`The party gets ${this.expedition.wages} gold.`);
        this.soundBoard.play('coin');
        return false;
    }

    offerSale() {
        const { dwarfGold, reducedWages } = this.expedition;
        this.phase = 'waiting';
        this.actionBar.show(`Vials of dragon's blood: ${this.expedition.vialCount()}. Durgin wants them all.`, [
            { label: `Sell them for ${dwarfGold} gold`, onClick: () => this.perform(() => this.playSale()) },
            { label: `Keep them, take ${reducedWages} gold`, onClick: () => this.perform(() => this.playRefusal()) }
        ]);
    }

    async playSale() {
        this.rollLog.add(`Durgin empties his purse: ${this.expedition.dwarfGold} gold. The vials are gone.`);
        this.expedition.sellVials();
        this.soundBoard.play('coin');
        await this.talk(this.dialogues.saleAccepted);
        return false;
    }

    async playRefusal() {
        this.rollLog.add(`Durgin counts out ${this.expedition.reducedWages} gold and not a coin more.`);
        this.expedition.refuseSale();
        this.soundBoard.play('coin');
        await this.talk(this.dialogues.saleRefused);
        return false;
    }

    async playScouting() {
        const { scout, check } = this.expedition.sendScout();
        const view = this.views.get(scout);
        view.setInvisible(true);
        this.rollLog.add(`${scout.name} reads a scroll and slips into the unknown cave. Durgin does not notice.`);
        await this.animator.wait(1100);
        this.rollLog.add(`${scout.name} whispers: "A red dragon. Asleep on a pile of gold."`);
        await this.rollCheck(`${scout.name} looks closer`, check);
        this.rollLog.add(check.isSuccess
            ? '"Three rings on his right paw. Red, green and blue. Like the Baron\'s."'
            : '"There was something on his paw. It was too dark to see."');
        view.setInvisible(false);
        await this.animator.wait(900);
        return false;
    }

    async playApproach() {
        const objection = this.expedition.raiseObjection();
        if (objection !== null) {
            await this.talk(this.dialogues.objections[objection]);
            this.rollLog.add('Durgin stands in the way. The party turns back.');
            return false;
        }
        if (!this.expedition.isDurginAlive()) await this.talk(this.dialogues.tolekAlone);
        this.offerThreshold();
        return true;
    }

    offerThreshold() {
        this.phase = 'waiting';
        this.actionBar.show('No reserves will follow, and there is no way back.', [
            { label: 'Go in anyway', onClick: () => this.scene.start('DragonScene') },
            { label: 'Step back', onClick: () => this.offerActions() }
        ]);
    }
}
