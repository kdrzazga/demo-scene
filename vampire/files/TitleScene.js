class TitleScene extends Phaser.Scene {
    constructor() {
        super('TitleScene');
        this.styles = new TextStyles();
        this.characterCatalog = new CharacterCatalog();
        this.chipCatalog = new ChipCatalog();
        this.rulesetNames = { classic: 'Classic', new: 'New' };
    }

    preload() {
        this.load.image('map', 'resources/map.png');
        this.load.image('guard-small', 'resources/chips/zombie.png');
        this.characterCatalog.preloadSmall(this);
        this.characterCatalog.preloadTokens(this);
        this.chipCatalog.preload(this);
    }

    create() {
        this.add.image(640, 360, 'map').setDisplaySize(1280, 940).setAlpha(0.22);
        this.add.text(640, 70, 'VAMPIRE', this.styles.make(58, this.styles.red)).setOrigin(0.5);
        this.add.text(640, 130, 'Choose your side', this.styles.make(22, this.styles.gold)).setOrigin(0.5);
        new HelpButton(this, 1244, 36);
        if (!this.registry.has('ruleset')) {
            this.registry.set('ruleset', 'new');
        }
        this.characterCatalog.hunters.forEach((hunter, index) => this.addPortrait(hunter, 170 + index * 210, 180));
        this.addPortrait(this.characterCatalog.vampire, 1030, 220);
        this.addSide(380, 'Lead the hunters', 'hunters', 'MapScene', 'Find the vampire and kill him\nbefore he turns 6 cities or 10 days pass.');
        new Dropdown(this, 1070, 36, 240, 'Rules', this.rulesetNames, this.registry.get('ruleset'), kind => this.registry.set('ruleset', kind));
        this.addSide(1030, 'Be the vampire', 'vampire', 'VampireMapScene', 'Hide, feed and plot. Turn 6 cities,\nkill all the hunters or survive 10 days.');
    }

    addPortrait(character, x, width) {
        this.add.image(x, 320, `${character.key}-small`).setDisplaySize(width, width * 1.25);
        this.add.text(x, 476, character.name, this.styles.make(18, this.styles.gold)).setOrigin(0.5);
    }

    addSide(x, label, humanSide, sceneName, goal) {
        new Button(this, x, 550, 280, label, () => this.startHunt(humanSide, sceneName));
        this.add.text(x, 612, goal, { ...this.styles.make(16), align: 'center', lineSpacing: 5 }).setOrigin(0.5);
    }

    startHunt(humanSide, sceneName) {
        const ruleset = new Ruleset(this.registry.get('ruleset'));
        const characters = new CharacterCatalog(ruleset);
        const hunters = characters.hunters.map(profile => new Combatant(profile));
        const vampire = new Combatant(characters.vampire);
        this.registry.set('hunt', new Hunt(new CityMap(), hunters, vampire, Math.random, humanSide, ruleset));
        this.scene.start(sceneName);
    }
}
