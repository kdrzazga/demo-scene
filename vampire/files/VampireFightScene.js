class VampireFightScene extends FightScene {
    constructor() {
        super('VampireFightScene');
    }

    createPanels(hunters) {
        const callbacks = {
            ...this.callbacks,
            onVampireChip: key => this.chooseChip(key),
            onVampireSlot: index => this.takeBack(index),
            onTarget: hunter => this.chooseTarget(hunter),
            onZombie: hunter => this.toggleZombie(hunter),
            hasSpareZombie: () => this.hasSpareZombie()
        };
        const centers = this.panelCenters[hunters.length];
        this.vampirePanel = new VampirePlanPanel(this, this.fight, callbacks);
        this.hunterPanels = hunters.map((hunter, index) => new HiddenHunterPanel(this, hunter, centers[index], this.fight, callbacks));
    }

    activeKeys() {
        return this.fight.activeHunters().map(hunter => hunter.key);
    }

    beginClash() {
        this.step = 'choosing';
        this.zombieKeys = this.activeKeys().slice(0, this.fight.zombies.length);
        this.fight.placeZombies(this.zombieKeys);
        this.title.setText(`${this.clashTitle()}, ${this.fight.isNight ? 'night' : 'day'}`);
        this.vampirePanel.beginClash();
        this.hunterPanels.forEach(panel => panel.beginClash());
        this.aimChip(null);
    }

    hasSpareZombie() {
        return this.zombieKeys.length < this.fight.zombies.length;
    }

    toggleZombie(hunter) {
        if (this.step !== 'choosing' || !this.activeKeys().includes(hunter.key)) {
            return;
        }
        if (this.zombieKeys.includes(hunter.key)) {
            this.zombieKeys = this.zombieKeys.filter(key => key !== hunter.key);
        } else if (this.hasSpareZombie()) {
            this.zombieKeys.push(hunter.key);
        }
        this.fight.placeZombies(this.zombieKeys);
        this.hunterPanels.forEach(panel => panel.showZombie());
    }

    aimChip(key) {
        this.aimedChip = key;
        this.aimedKeys = [];
        this.refreshChoice();
    }

    targetableKeys() {
        return this.fight.targetableHunters(this.vampirePanel.plan.length).map(hunter => hunter.key);
    }

    targetCount(key) {
        return this.fight.targetCount(key, this.vampirePanel.plan.length);
    }

    chooseChip(key) {
        if (this.step !== 'choosing' || this.vampirePanel.planIsComplete() || this.vampirePanel.copiesToPlan(key) === 0) {
            return;
        }
        const targetCount = this.targetCount(key);
        const everyone = this.targetableKeys();
        if (targetCount === 0 || targetCount === everyone.length) {
            this.addChoice(key, everyone.slice(0, targetCount));
        } else {
            this.aimChip(key);
        }
    }

    chooseTarget(hunter) {
        if (this.step !== 'choosing' || !this.aimedChip || !this.targetableKeys().includes(hunter.key)) {
            return;
        }
        this.aimedKeys = this.aimedKeys.includes(hunter.key) ? this.aimedKeys.filter(key => key !== hunter.key) : [...this.aimedKeys, hunter.key];
        if (this.aimedKeys.length === this.targetCount(this.aimedChip)) {
            this.addChoice(this.aimedChip, this.aimedKeys);
        } else {
            this.refreshChoice();
        }
    }

    addChoice(chip, targets) {
        this.vampirePanel.changePlan([...this.vampirePanel.plan, { chip: chip, targets: targets }]);
        this.aimChip(null);
    }

    takeBack(slotIndex) {
        if (this.step !== 'choosing') {
            return;
        }
        const remaining = this.vampirePanel.plan.filter((choice, index) => index !== slotIndex);
        this.vampirePanel.changePlan(remaining.map((choice, step) => ({ chip: choice.chip, targets: this.fight.retarget(choice, step) })));
        this.aimChip(null);
    }

    refreshChoice() {
        this.hunterPanels.forEach(panel => {
            const isAimed = this.aimedKeys.includes(panel.hunter.key);
            panel.setTargeted(isAimed);
            panel.setAimable(this.aimedChip !== null && this.targetableKeys().includes(panel.hunter.key) && !isAimed);
        });
        this.vampirePanel.changePlan(this.vampirePanel.plan);
        this.vampirePanel.showAimed(this.aimedChip);
        this.story.setText(this.describeChoice());
        this.refreshButton();
    }

    describeChoice() {
        if (this.aimedChip) {
            const missing = this.targetCount(this.aimedChip) - this.aimedKeys.length;
            const name = this.narrator.chipCatalog.find(this.aimedChip).name;
            const verb = this.aimedChip === 'scare' ? 'drive out of the fight' : 'attack';
            return `${name}: click the portrait of ${missing} ${missing === 1 ? 'hunter' : 'hunters'} to ${verb}.`;
        }
        const lines = ['Choose three of your chips, in the order you want to play them.', 'Click a chip in a slot to take it back.'];
        const evaders = this.fight.activeHunters().filter(hunter => !this.fight.targetableHunters(0).includes(hunter));
        if (evaders.length > 0) {
            lines.push(`${evaders.map(hunter => hunter.name).join(' and ')} cannot be a target of your first chip.`);
        }
        if (this.fight.zombies.length > 0) {
            lines.push('Each zombie stops the chips of the hunter it stands next to. Click a zombie to take it away, then click where it should stand.');
        }
        return lines.join('\n');
    }

    refreshButton() {
        const ready = this.vampirePanel.planIsComplete();
        const waitingLabel = this.aimedChip ? 'Click a hunter to attack' : 'Choose your chips';
        this.mainButton.setLabel(ready ? 'Fight!' : waitingLabel).setEnabled(ready);
    }

    startClash() {
        const hunterPlans = this.mind.planHunters();
        this.hunterPanels.forEach(panel => { panel.plan = hunterPlans[panel.hunter.key] || []; });
        this.vampirePlan = this.vampirePanel.plan;
        this.fight.startClash(hunterPlans, this.vampirePlan);
        this.playAction();
    }
}
