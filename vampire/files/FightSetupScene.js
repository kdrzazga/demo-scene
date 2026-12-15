class FightSetupScene extends Phaser.Scene {
    constructor() {
        super('FightSetupScene');
        this.styles = new TextStyles();
        this.chipCatalog = new ChipCatalog();
        this.characterCatalog = new CharacterCatalog();
        this.hunterSpacing = 290;
        this.firstHunterX = 185;
        this.vampireX = 1085;
        this.portraitY = 215;
    }

    preload() {
        this.characterCatalog.preloadSmall(this);
        this.chipCatalog.preload(this);
    }

    create() {
        if (!this.registry.has('fightSetup')) {
            this.registry.set('fightSetup', new FightSetup());
        }
        this.setup = this.registry.get('fightSetup');
        this.refreshers = [];
        new HelpButton(this, 1244, 38);
        this.add.text(640, 38, 'PREPARE THE FIGHT', this.styles.make(26, this.styles.gold)).setOrigin(0.5);
        this.add.text(640, 588, 'Choose who fights, day or night, and how many zombies protect the vampire.', this.styles.make(16)).setOrigin(0.5);
        this.setup.hunters.forEach((hunter, index) => this.addHunter(hunter, this.firstHunterX + index * this.hunterSpacing));
        this.addVampire();
        new Button(this, 340, 660, 260, 'Restore all HP', () => {
            this.setup.restoreAll();
            this.refresh();
        });
        const sideButton = new Button(this, 640, 660, 260, '', () => {
            this.setup.switchSide();
            this.refresh();
        });
        this.refreshers.push(() => sideButton.setLabel(`You play: the ${this.setup.humanSide}`));
        const startButton = new Button(this, 940, 660, 260, 'Start the fight', () => this.scene.start(this.setup.fightScene()));
        this.refreshers.push(() => startButton.setEnabled(this.setup.canStart()));
        this.refresh();
    }

    refresh() {
        this.refreshers.forEach(refresher => refresher());
    }

    addPortrait(combatant, x) {
        const portrait = this.add.image(x, this.portraitY, `${combatant.key}-small`).setDisplaySize(200, 250);
        this.add.text(x, 358, combatant.name, this.styles.make(20, this.styles.gold)).setOrigin(0.5);
        const healthBar = new HealthBar(this, x, 388, 200, combatant);
        this.refreshers.push(() => healthBar.refresh());
        return portrait;
    }

    addHunter(hunter, x) {
        const portrait = this.addPortrait(hunter, x);
        const button = new Button(this, x, 440, 200, '', () => {
            this.setup.toggleHunter(hunter);
            this.refresh();
        });
        this.refreshers.push(() => {
            const fights = this.setup.fightingHunters().includes(hunter);
            portrait.setAlpha(fights ? 1 : 0.35);
            button.setEnabled(hunter.isAlive());
            button.setLabel(hunter.isAlive() ? (fights ? 'Fights' : 'Stays away') : 'Dead');
        });
    }

    addVampire() {
        this.addPortrait(this.setup.vampire, this.vampireX);
        const phaseButton = new Button(this, this.vampireX, 440, 200, '', () => {
            this.setup.isNight = !this.setup.isNight;
            this.refresh();
        });
        const zombieButton = new Button(this, this.vampireX, 510, 200, '', () => {
            this.setup.cycleZombies();
            this.refresh();
        });
        this.refreshers.push(() => {
            phaseButton.setLabel(this.setup.isNight ? 'Night' : 'Day');
            zombieButton.setLabel(`Zombies: ${this.setup.zombieCount}`);
        });
    }
}
