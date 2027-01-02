class HuntPanel {
    constructor(scene, hunt, onSelect, onMainButton) {
        this.scene = scene;
        this.hunt = hunt;
        this.left = 992;
        this.width = 276;
        this.center = this.left + this.width / 2;
        this.journalTop = 376;
        this.journalBottom = 640;
        this.styles = new TextStyles();
        this.kindColors = { news: this.styles.pale, clue: this.styles.gold, danger: this.styles.red };
        this.journalTexts = [];
        scene.add.rectangle(1130, 360, 300, 720, 0x150a0e);
        scene.add.rectangle(981, 360, 2, 720, 0xa57b35);
        this.title = scene.add.text(this.left, 12, '', this.styles.make(22, this.styles.gold));
        this.subtitle = scene.add.text(this.left, 42, '', this.styles.make(14));
        this.turnMarks = Array.from({ length: hunt.turnsPerDay }, (_, index) => this.addTurnMark(index));
        this.cards = hunt.hunters.map((hunter, index) => this.addCard(hunter, 122 + index * 60, () => onSelect(hunter)));
        this.vampireCard = this.addCard(hunt.vampire, 302, () => {});
        scene.add.rectangle(this.center, 338, this.width, 1, 0xa57b35);
        scene.add.text(this.left, 346, 'News', this.styles.make(16, this.styles.gold));
        this.button = new Button(scene, this.center, 684, this.width, '', onMainButton);
    }

    addTurnMark(index) {
        const color = index < this.hunt.dayTurns ? 0xf2c14a : 0x6f86c9;
        return this.scene.add.circle(this.left + 10 + index * 28, 76, 8, color).setStrokeStyle(2, 0xffffff);
    }

    addCard(character, y, onClick) {
        const frame = this.scene.add.rectangle(this.center, y, this.width, 54, 0x24131a).setStrokeStyle(1, 0x5a3a24);
        frame.setInteractive({ useHandCursor: true }).on('pointerdown', onClick);
        this.scene.add.image(this.left + 27, y, `${character.key}-token`).setDisplaySize(44, 44);
        this.scene.add.text(this.left + 56, y - 24, character.name, this.styles.make(15, this.styles.gold));
        const status = this.scene.add.text(this.left + 56, y + 9, '', this.styles.make(12));
        const healthBar = new HealthBar(this.scene, this.left + 160, y + 1, 208, character);
        healthBar.setHeight(13);
        return { character, frame, status, healthBar };
    }

    refresh(selectedHunter, cityOf) {
        const dayPart = this.hunt.isNight() ? 'night' : 'day';
        const victimCount = Object.keys(this.hunt.visibleVictims()).length;
        const victims = `${this.hunt.vampireIsHuman() ? 'Cities turned' : 'Victims found'}: ${victimCount} of ${this.hunt.citiesToTurn}`;
        this.title.setText(this.hunt.turn === 0 ? 'Before the hunt' : `Day ${this.hunt.dayNumber()}, ${dayPart}`);
        this.subtitle.setText(`Turn ${this.hunt.turn} of ${this.hunt.lastTurn}. ${victims}`);
        this.turnMarks.forEach((mark, index) => {
            const isNow = index === this.hunt.turnOfDay();
            mark.setAlpha(isNow ? 1 : 0.35).setScale(isNow ? 1.2 : 0.85);
        });
        for (const card of this.cards) {
            const isSelected = card.character === selectedHunter;
            card.frame.setStrokeStyle(isSelected ? 2 : 1, isSelected ? 0xfff2a8 : 0x5a3a24);
            card.frame.setFillStyle(card.character.isAlive() ? 0x24131a : 0x0a0507);
            card.healthBar.refresh();
            card.status.setText(this.describeHunter(card.character, cityOf(card.character)));
        }
        this.vampireCard.healthBar.refresh();
        this.vampireCard.status.setText(this.describeVampire());
        this.showJournal();
    }

    describeVampire() {
        if (!this.hunt.vampireIsHuman()) {
            const scares = this.hunt.ruleset.hasScare ? `, scare fights left: ${this.hunt.scareFightsLeft}` : '';
            return `Zombies: ${this.hunt.servantCount()}${scares}`;
        }
        const extras = this.hunt.ruleset.hasScare ? `, scare fights: ${this.hunt.scareFightsLeft}, thieves: ${this.hunt.thievesLeft()}` : '';
        return `Zombies: ${this.hunt.zombieCount}, guards: ${Object.keys(this.hunt.guards).length}, plot points: ${this.hunt.plotPoints()}${extras}`;
    }

    describeHunter(hunter, cityKey) {
        const bleeding = hunter.bleedingPerTurn();
        const place = this.describePlace(hunter, cityKey);
        return hunter.isAlive() && bleeding > 0 ? `${place}, bleeds ${bleeding}` : place;
    }

    describePlace(hunter, cityKey) {
        const city = this.hunt.cityName(cityKey);
        if (!hunter.isAlive()) {
            return `Died in ${city}`;
        }
        if (this.hunt.vampireIsHuman() && !this.hunt.seesHunter(hunter)) {
            return 'Out of sight';
        }
        if (this.hunt.inJail(hunter)) {
            return `In jail in ${city} until turn ${this.hunt.plot.releaseTurn}`;
        }
        if (this.hunt.isFeasting(hunter)) {
            return `At a feast in ${city} until dawn`;
        }
        if (cityKey !== this.hunt.hunterAt(hunter)) {
            return `${this.hunt.cityName(this.hunt.hunterAt(hunter))} to ${city}`;
        }
        return this.hunt.foughtThisTurn.has(hunter.key) ? `${city}, done for this turn` : city;
    }

    showJournal() {
        this.journalTexts.forEach(text => text.destroy());
        this.journalTexts = [];
        let y = this.journalTop;
        const entries = this.hunt.journal.filter(entry => !(entry.isForHuntersOnly && this.hunt.vampireIsHuman()));
        for (const entry of entries.reverse()) {
            const style = { ...this.styles.make(13, this.kindColors[entry.kind]), wordWrap: { width: this.width } };
            const text = this.scene.add.text(this.left, y, `${entry.turn}. ${entry.text}`, style);
            if (y + text.height > this.journalBottom) {
                text.destroy();
                return;
            }
            text.setAlpha(entry.turn >= this.hunt.turn - 1 ? 1 : 0.55);
            this.journalTexts.push(text);
            y += text.height + 5;
        }
    }
}
