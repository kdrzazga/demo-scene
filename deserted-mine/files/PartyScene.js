class PartyScene extends Phaser.Scene {
    constructor(key) {
        super(key);
        this.mercenaryKeys = ['zawisza', 'palladyn', 'lovelas', 'kuba'];
        this.reserveKeys = ['lump', 'dwarf-sg', 'goblin-g'];
        this.panelTop = 512;
        this.fieldTop = 250;
        this.rowX = { 1: 420, 2: 270, 3: 110 };
        this.enemyRowX = { 1: 880 };
        this.stagger = 26;
        this.mood = 'cave';
        this.chamberShades = ['violet', 'red', 'brown', 'grey'];
    }

    currentExpedition() {
        if (!this.registry.has('expedition')) this.startExpedition();
        return this.registry.get('expedition');
    }

    startExpedition() {
        this.registry.set('expedition', new Expedition(new Dice(), this.mercenaryKeys, 'oldGallery', this.reserveKeys));
    }

    createStage(monsters, turnOrderBar) {
        const styles = new TextStyles();
        const chamber = this.expedition.chamber;
        const place = chamber ? `${this.expedition.branch.key}-${chamber.number}` : 'entrance';
        const caveSeed = `${this.expedition.caveSeed}-${place}`;
        this.phase = 'waiting';
        new TextureFactory(this).createAll();
        this.backdrop = this.createBackdrop(caveSeed);
        if (chamber?.isFlooded) this.backdrop.addWater();
        if (chamber?.isOgreLair) this.backdrop.addOldClothes(690, 460);
        if (chamber?.isLit) this.showLight();
        this.add.rectangle(0, this.panelTop, 1280, 720 - this.panelTop, 0x17110c).setOrigin(0).setStrokeStyle(2, 0x5a4630);
        this.heroPanel = new HeroPanel(this, 24, this.panelTop + 18);
        this.actionBar = new ActionBar(this, 330, this.panelTop + 14);
        this.rollLog = new RollLog(this, 850, this.panelTop + 14, 410, 180, this.expedition.logLines);
        this.purseText = this.add.text(1264, 486, '', styles.make(14, styles.gold, { stroke: '#120c08', strokeThickness: 4 }))
            .setOrigin(1, 0).setDepth(700);
        this.refreshPurse();
        this.createViews(monsters);
        this.animator = new BattleAnimator(this, this.views, new DiceView(this, 650, 220), turnOrderBar, this.rollLog);
        this.soundBoard = new SoundBoard(this);
        new SoundSwitch(this, 812, 716);
        new Ambience(this, this.soundBoard).start(this.mood);
        this.input.on('pointerdown', (pointer, objectsOver) => {
            if (objectsOver.length === 0) this.hurryPlayback();
        });
    }

    createBackdrop(caveSeed) {
        return new CaveBackdrop(this, 1280, 180, this.panelTop, caveSeed, this.chamberShade());
    }

    chamberShade() {
        const chamber = this.expedition.chamber;
        return chamber ? this.chamberShades[(chamber.number - 1) % this.chamberShades.length] : 'brown';
    }

    createViews(monsters) {
        const handlers = {
            onClick: fighter => this.clickFighter(fighter),
            onHover: fighter => this.showInPanel(fighter),
            onLeave: () => this.showInPanel(this.fighterInFocus())
        };
        this.fighters = [...this.expedition.livingHeroes(), ...monsters];
        this.views = new Map(this.fighters.map(fighter => [fighter, new FighterView(this, fighter, handlers)]));
        this.views.forEach((view, fighter) => view.showHp(fighter.hp));
        this.arrangeFighters((view, x, y) => view.placeAt(x, y));
    }

    showLight() {
        const light = this.add.rectangle(0, 0, 1280, this.panelTop, 0xffc870, 0).setOrigin(0).setBlendMode(Phaser.BlendModes.ADD);
        this.tweens.add({ targets: light, fillAlpha: 0.16, duration: 500 });
    }

    arrangeFighters(place) {
        for (const row of [1, 2, 3]) {
            const inRow = this.fighters.filter(fighter => fighter.row === row);
            this.arrangeLine(inRow.filter(fighter => fighter.isHero), this.rowX[row], place);
            this.arrangeLine(inRow.filter(fighter => !fighter.isHero), this.enemyRowX[row], place);
        }
    }

    arrangeLine(fighters, x, place) {
        const formation = new Formation(fighters);
        const spread = formation.step < 80 ? this.stagger * 3 : this.stagger;
        fighters.forEach((fighter, index) => {
            const offset = index % 2 === 0 ? -this.stagger : spread;
            place(this.views.get(fighter), x + offset, this.fieldTop + formation.heightOf(fighter));
        });
    }

    switchRow(fighter) {
        if (!fighter.isMercenary) return;
        fighter.switchRow();
        this.arrangeFighters((view, x, y) => view.slideTo(x, y));
    }

    showInPanel(fighter) {
        if (!fighter) return;
        this.heroPanel.show(fighter, this.views.get(fighter).shownHp);
    }

    refreshPurse() {
        this.purseText.setText(this.expedition.describePurse());
    }

    hurryPlayback() {
        if (this.phase === 'playing') this.animator.hurry();
    }

    startPlaying() {
        this.phase = 'playing';
        this.clearTargets();
        this.actionBar.clear();
        this.animator.resetPace();
    }

    markTargets(targets, color) {
        this.clearTargets();
        targets.forEach(target => this.views.get(target).setTargeted(true, color));
    }

    clearTargets() {
        this.views.forEach(view => view.setTargeted(false));
    }

    corkChoices(refresh) {
        return this.expedition.vialCarriers().map(carrier => ({
            label: `${carrier.name}: ${carrier.describeVials()}`,
            onClick: () => {
                carrier.toggleCorks();
                refresh();
            }
        }));
    }

    showBanner(text, color) {
        const styles = new TextStyles();
        this.add.text(640, 330, text, styles.make(40, color, { stroke: '#120c08', strokeThickness: 8 }))
            .setOrigin(0.5).setDepth(1000);
    }

    showDefeat() {
        this.phase = 'finished';
        const isStone = !this.expedition.isLost();
        this.showBanner(isStone ? 'Everyone is stone' : 'The mercenaries are dead', new TextStyles().red);
        if (isStone) this.offerEnding('The basilisk has all the time in the world.', 'statues');
        else if (this.expedition.isOver()) this.offerEnding('No one is left, here or in the tavern.', 'nextTeam');
        else this.offerFleeing();
    }

    offerFleeing() {
        const dwarves = this.expedition.livingPeople().map(dwarf => dwarf.name);
        const prompt = dwarves.length > 0 ? `${dwarves.join(' and ')} back to the entrance!` : 'No one comes back.';
        this.actionBar.show(prompt, [{ label: 'To the entrance', onClick: () => this.returnToEntrance() }]);
    }

    returnToEntrance() {
        this.expedition.branch.returnToEntrance();
        this.scene.start('EntranceScene');
    }

    offerEnding(prompt, ending) {
        this.actionBar.show(prompt, [{ label: 'Continue', onClick: () => this.goToEnding(ending) }]);
    }

    goToEnding(ending) {
        this.scene.start('EndingScene', { ending });
    }

    describeSurvivors() {
        return `Mercenaries alive: ${this.expedition.livingMercenaries().length} of ${this.expedition.mercenaries.length}`;
    }
}
