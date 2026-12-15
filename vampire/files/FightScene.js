class FightScene extends Phaser.Scene {
    constructor(sceneName = 'FightScene') {
        super(sceneName);
        this.styles = new TextStyles();
        this.panelCenters = { 1: [640], 2: [380, 900], 3: [220, 640, 1060] };
        this.pauseAfterReveal = 350;
    }

    create() {
        const setup = this.registry.get('fightSetup');
        this.setup = setup;
        const hunters = setup.fightingHunters();
        this.fight = setup.createFight(Math.random);
        this.mind = setup.createMind(this.fight, Math.random);
        this.narrator = setup.createNarrator(hunters);
        this.paintBackdrop(setup.isNight);
        this.title = this.add.text(24, 18, '', this.styles.make(22, this.styles.gold));
        this.story = this.add.text(24, 54, '', { ...this.styles.make(15), lineSpacing: 5, wordWrap: { width: 480 } });
        this.hint = this.add.text(640, 702, '', this.styles.make(15)).setOrigin(0.5);
        this.mainButton = new Button(this, 640, 662, 280, '', () => this.onMainButton());
        this.callbacks = {
            onHint: chip => this.showHint(chip),
            onPopup: (x, y, text, color) => this.showPopup(x, y, text, color),
            onChoose: () => this.refreshButton()
        };
        this.createPanels(hunters);
        new HelpButton(this, 1256, 24);
        this.beginClash();
    }

    createPanels(hunters) {
        const centers = this.panelCenters[hunters.length];
        this.vampirePanel = new VampirePanel(this, this.fight, this.callbacks);
        this.hunterPanels = hunters.map((hunter, index) => new HunterPanel(this, hunter, centers[index], this.fight, this.callbacks));
    }

    paintBackdrop(isNight) {
        const [top, bottom] = isNight ? [0x0c1026, 0x1c070c] : [0x5a4630, 0x1d1410];
        const backdrop = this.add.graphics();
        backdrop.fillGradientStyle(top, top, bottom, bottom, 1);
        backdrop.fillRect(0, 0, this.scale.width, this.scale.height);
        backdrop.lineStyle(1, 0xa57b35, 0.4);
        backdrop.lineBetween(24, 262, this.scale.width - 24, 262);
    }

    beginClash() {
        this.step = 'choosing';
        this.mind.placeZombies();
        this.vampirePlan = this.mind.planClash();
        this.title.setText(`${this.clashTitle()}, ${this.fight.isNight ? 'night' : 'day'}`);
        this.story.setText(`${this.narrator.opening}\nChoose three chips for each hunter, in the order you want to play them.\nClick a chip in a slot to take it back.`);
        this.vampirePanel.beginClash();
        this.hunterPanels.forEach(panel => panel.beginClash());
        this.refreshButton();
    }

    clashTitle() {
        return `Clash ${this.fight.clashNumber} of ${this.fight.maxClashes}`;
    }

    presentPanels() {
        return this.hunterPanels.filter(panel => panel.isPresent());
    }

    refreshButton() {
        const ready = this.presentPanels().every(panel => panel.planIsComplete());
        this.mainButton.setLabel(ready ? 'Fight!' : 'Choose your chips').setEnabled(ready);
    }

    onMainButton() {
        if (this.step === 'choosing') {
            this.startClash();
        } else if (this.step === 'reading' && this.fight.clashIsRunning()) {
            this.playAction();
        } else if (this.step === 'reading') {
            this.beginClash();
        } else if (this.step === 'finished') {
            this.setup.finish(this.fight);
            this.scene.start(this.setup.nextScene);
        }
    }

    startClash() {
        const hunterPlans = Object.fromEntries(this.presentPanels().map(panel => [panel.hunter.key, panel.plan]));
        this.fight.startClash(hunterPlans, this.vampirePlan);
        this.playAction();
    }

    playAction() {
        const actionIndex = this.fight.actionNumber - 1;
        this.step = 'revealing';
        this.mainButton.setEnabled(false);
        this.title.setText(`${this.clashTitle()}, action ${actionIndex + 1} of ${this.fight.actionsPerClash}`);
        this.hunterPanels.forEach(panel => panel.showAction(actionIndex));
        this.vampirePanel.reveal(actionIndex, this.vampirePlan[actionIndex].chip, () => {
            this.time.delayedCall(this.pauseAfterReveal, () => this.showReport(this.fight.playAction()));
        });
    }

    showReport(report) {
        this.vampirePanel.showResult(report);
        for (const result of report.hunterResults) {
            this.hunterPanels.find(panel => panel.hunter === result.hunter).showResult(result);
        }
        this.story.setText(this.narrator.describe(report).join('\n'));
        this.step = report.outcome ? 'finished' : 'reading';
        if (report.outcome) {
            this.title.setText(this.narrator.describeOutcome(report.outcome));
        }
        this.mainButton.setLabel(this.nextStepLabel(report)).setEnabled(true);
    }

    nextStepLabel(report) {
        if (report.outcome) {
            return this.setup.finishLabel;
        }
        return this.fight.clashIsRunning() ? 'Next action' : 'Next clash';
    }

    showHint(chip) {
        this.hint.setText(chip.description ? `${chip.name}: ${chip.description}` : chip.name);
    }

    showPopup(x, y, text, color) {
        const style = { ...this.styles.make(44, color), stroke: '#000000', strokeThickness: 6 };
        const popup = this.add.text(x, y, text, style).setOrigin(0.5).setDepth(10);
        this.tweens.add({ targets: popup, y: y - 60, alpha: 0, duration: 1500, ease: 'Quad.easeIn', onComplete: () => popup.destroy() });
    }
}
