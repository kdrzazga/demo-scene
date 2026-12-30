class GameScene extends Phaser.Scene {
    constructor() {
        super('Game');
        this.stepDelay = 1100;
        this.logLength = 4;
        this.centre = 640;
        this.lowestBasicHp = 7;
        this.highestBasicHp = 13;
        this.basicHp = 10;
        this.isTwoPlayers = false;
        this.chosenIndex = null;
    }

    create() {
        this.view = new BoardView(this);
        this.diceHints = new DiceHints();
        this.sounds = new SoundBoard(this);
        this.effects = new BoardEffects(this, this.view, this.sounds);
        this.monsterViews = [];
        this.addSoundSwitch();
        this.showMenu();
    }

    addSoundSwitch() {
        const label = this.add.text(1260, 710, 'Sound: on (M)', { fontFamily: 'Verdana', fontSize: '14px', color: '#b8a888' })
            .setOrigin(1).setDepth(2).setInteractive({ useHandCursor: true });
        const toggle = () => {
            this.sound.mute = !this.sound.mute;
            label.setText(`Sound: ${this.sound.mute ? 'off' : 'on'} (M)`);
        };
        label.on('pointerdown', toggle);
        this.input.keyboard.on('keydown-M', toggle);
    }

    showMonsters(monsterViews) {
        this.monsterViews.forEach(monsterView => monsterView.destroy());
        this.monsterViews = monsterViews;
    }

    showMenu() {
        this.chosenIndex = null;
        this.showMonsters(new MonsterCatalog().createAll(this.basicHp).map(({ name }, index) => new MonsterView(this, this.menuX(index), 480, name, 1)));
        this.drawMenu();
    }

    menuX(index) {
        return 140 + index * 200;
    }

    drawMenu() {
        const { view, centre, basicHp, chosenIndex } = this;
        const monsters = new MonsterCatalog().createAll(basicHp);
        const isChoosingOpponent = chosenIndex !== null;
        view.clear();
        view.text(centre, 55, 'MONSTER FIGHT', 48, '#e8b64c');
        view.drawButton(centre - 125, 'Against the computer', () => this.setTwoPlayers(false), { y: 125, width: 235, isSelected: !this.isTwoPlayers });
        view.drawButton(centre + 125, 'Two players', () => this.setTwoPlayers(true), { y: 125, width: 235, isSelected: this.isTwoPlayers });
        view.drawButton(centre - 125, '−', () => this.setBasicHp(basicHp - 1), { y: 185, width: 50, isSelected: basicHp > this.lowestBasicHp });
        view.text(centre, 185, `Basic HP: ${basicHp}`, 20);
        view.drawButton(centre + 125, '+', () => this.setBasicHp(basicHp + 1), { y: 185, width: 50, isSelected: basicHp < this.highestBasicHp });
        view.text(centre, 240, this.menuPrompt(isChoosingOpponent), 22);
        const powerLabel = view.text(centre, 335, 'Point at a name to see its S power', 16, '#cfc0a0');
        if (isChoosingOpponent) {
            const others = monsters.filter((_, index) => index !== chosenIndex);
            view.drawButton(centre - 125, 'Random opponent', () => this.startGame(monsters[chosenIndex], Phaser.Utils.Array.GetRandom(others)), { y: 290, width: 235 });
            view.drawButton(centre + 125, 'Back', () => this.chooseMonster(null), { y: 290, width: 235 });
        }
        monsters.forEach((monster, index) => {
            const onClick = isChoosingOpponent && index !== chosenIndex
                ? () => this.startGame(monsters[chosenIndex], monster)
                : () => this.chooseMonster(isChoosingOpponent ? null : index);
            view.drawButton(this.menuX(index), monster.name, onClick, { y: 620, width: 185, isSelected: !isChoosingOpponent || index === chosenIndex })
                .on('pointerover', () => powerLabel.setText(`${monster.name}: ${monster.power}`));
            view.text(this.menuX(index), 662, `❤️ ${monster.maxHp}`, 18);
        });
    }

    menuPrompt(isChoosingOpponent) {
        if (this.isTwoPlayers) {
            return `Player ${isChoosingOpponent ? 2 : 1}, choose your monster`;
        }
        return isChoosingOpponent ? 'Choose the opponent' : 'Choose your monster';
    }

    chooseMonster(index) {
        this.chosenIndex = index;
        this.drawMenu();
    }

    setTwoPlayers(isTwoPlayers) {
        this.isTwoPlayers = isTwoPlayers;
        this.drawMenu();
    }

    setBasicHp(basicHp) {
        this.basicHp = Phaser.Math.Clamp(basicHp, this.lowestBasicHp, this.highestBasicHp);
        this.drawMenu();
    }

    startGame(firstChoice, secondChoice) {
        const dice = new Dice();
        this.humanIndex = Math.random() < 0.5 ? 0 : 1;
        const monsters = this.humanIndex === 0 ? [firstChoice, secondChoice] : [secondChoice, firstChoice];
        this.duel = new Duel(...monsters, dice, new CardMarket(new CardCatalog().createCards()));
        this.computer = new ComputerPlayer(dice.faces);
        this.log = [];
        this.showMonsters([new MonsterView(this, 145, 175, monsters[0].name, 1), new MonsterView(this, 1135, 175, monsters[1].name, -1)]);
        this.duel.start();
        this.beginTurn();
    }

    beginTurn() {
        this.diceToExchange = new Set();
        this.pendingCard = null;
        this.refresh();
        this.effects.tossDice(this.duel.pool.all.map((_, index) => index));
        if (!this.isHumanTurn()) {
            this.playComputerTurn();
        }
    }

    isHumanTurn() {
        return this.isTwoPlayers || this.duel.activeIndex === this.humanIndex;
    }

    playerName(index) {
        const isFirstPlayer = index === this.humanIndex;
        if (this.isTwoPlayers) {
            return isFirstPlayer ? 'PLAYER 1' : 'PLAYER 2';
        }
        return isFirstPlayer ? 'YOU' : 'COMPUTER';
    }

    refresh() {
        const { duel, view } = this;
        view.clear();
        duel.players.forEach((player, index) => view.drawMonster(index === 0 ? 145 : 1135, player,
            `${this.playerName(index)}  ${index === 0 ? '◀ wins on the left' : 'wins on the right ▶'}`, index === duel.activeIndex));
        const isDigging = this.isHumanTurn() && duel.phase === 'placing traps';
        const cardFields = this.pendingCard ? this.pendingCard.choices(duel).filter(choice => choice.field) : [];
        const fieldChoices = isDigging ? duel.trapChoices() : cardFields;
        const onField = choice => isDigging ? this.digTrap(choice) : this.buy(this.pendingCard, choice);
        view.drawTrack(60, duel.tracks.red, duel.players, fieldChoices, onField);
        view.drawTrack(130, duel.tracks.blue, duel.players, fieldChoices, onField);
        view.text(this.centre, 250, this.log.join('\n'), 14, '#cfc0a0', 700);
        duel.market.faceUp.forEach((card, index) => {
            const isAvailable = this.isHumanTurn() && !this.pendingCard && duel.canBuy(card);
            view.drawCard(this.centre + (index - 1) * 220, card, duel.priceOf(card), isAvailable, () => this.pickCard(card));
        });
        view.text(this.centre, 515, this.prompt(), 18, '#e8b64c');
        const canExchange = this.isHumanTurn() && duel.phase === 'tossing' && duel.retossesLeft > 0;
        duel.pool.all.forEach((die, index) => {
            const x = this.centre + (index - (duel.pool.all.length - 1) / 2) * 82;
            view.drawDie(x, die, this.diceToExchange.has(index), this.diceHints.hintFor(duel, die.face), canExchange ? () => this.toggleDie(index) : null);
        });
        const buttons = this.buttons();
        buttons.forEach(({ label, action }, index) =>
            view.drawButton(this.centre + (index - (buttons.length - 1) / 2) * 215, label, action));
    }

    prompt() {
        const { duel } = this;
        if (duel.winner) {
            const reason = duel.winReason === 'knockout' ? 'by knockout' : `on the ${duel.winReason} track`;
            const winnerName = this.playerName(duel.players.indexOf(duel.winner));
            return `${winnerName} ${winnerName === 'YOU' ? 'WIN' : 'WINS'} ${reason}!`;
        }
        if (!this.isHumanTurn()) {
            return `${duel.activePlayer.monster.name} is playing...`;
        }
        const instruction = this.instruction();
        return this.isTwoPlayers ? `${this.playerName(duel.activeIndex)}: ${instruction}` : instruction;
    }

    instruction() {
        const { duel } = this;
        if (this.pendingCard) {
            return this.pendingCard.name === 'Trap' ? 'Click a field for the trap' : 'Choose a permanent card';
        }
        return {
            'tossing': duel.retossesLeft > 0 ? 'Click the dice you want to exchange' : 'No tosses left',
            'choosing track': 'S power: choose an indicator to move 1 field',
            'placing traps': `S power: click a field for a trap (${duel.trapsToPlace} left)`,
            'resolved': 'Buy cards or end your turn'
        }[duel.phase];
    }

    buttons() {
        const { duel } = this;
        if (duel.winner) {
            return [{ label: 'Play again', action: () => this.showMenu() }];
        }
        if (!this.isHumanTurn()) {
            return [];
        }
        if (this.pendingCard) {
            const cardButtons = this.pendingCard.choices(duel).filter(choice => choice.card)
                .map(choice => ({ label: choice.card.name, action: () => this.buy(this.pendingCard, choice) }));
            return [...cardButtons, { label: 'Cancel', action: () => this.setPendingCard(null) }];
        }
        if (duel.phase === 'tossing') {
            const canToss = duel.retossesLeft > 0 && this.diceToExchange.size > 0;
            return [
                ...(canToss ? [{ label: `Exchange (${duel.retossesLeft} left)`, action: () => this.exchangeDice() }] : []),
                { label: 'Use these dice', action: () => this.useDice() }
            ];
        }
        if (duel.phase === 'choosing track') {
            return [
                { label: 'Red', action: () => this.perform(() => duel.chooseTrack('red')) },
                { label: 'Blue', action: () => this.perform(() => duel.chooseTrack('blue')) },
                { label: 'Skip', action: () => this.perform(() => duel.skipTrackChoice()) }
            ];
        }
        if (duel.phase === 'placing traps') {
            return [{ label: 'Skip', action: () => this.perform(() => duel.skipTraps()) }];
        }
        return [
            ...(duel.canSwapOffer() ? [{ label: 'Swap cards  ⚡1', action: () => this.perform(() => duel.swapOffer(), 'swaps the cards') }] : []),
            { label: 'End turn', action: () => this.endTurn() }
        ];
    }

    toggleDie(index) {
        if (!this.diceToExchange.delete(index)) {
            this.diceToExchange.add(index);
        }
        this.refresh();
    }

    exchangeDice() {
        const keptDice = this.duel.pool.all.map((_, index) => index).filter(index => !this.diceToExchange.has(index));
        const tossedDice = [...this.diceToExchange];
        this.duel.retoss(keptDice);
        this.diceToExchange.clear();
        this.refresh();
        this.effects.tossDice(tossedDice);
    }

    useDice() {
        this.diceToExchange.clear();
        this.perform(() => this.duel.finishTossing(), this.describePower());
    }

    describePower() {
        const { monster } = this.duel.activePlayer;
        const specialCount = this.duel.pool.count('special');
        const isWorking = monster.gazeFor(specialCount) + monster.discountFor(specialCount) + monster.drainFor(specialCount) > 0;
        return isWorking ? monster.describeSpecial(specialCount) : '';
    }

    digTrap({ colour, field }) {
        this.perform(() => this.duel.placeTrap(colour, field), `digs a trap on ${colour} field ${field}`);
    }

    pickCard(card) {
        const [firstChoice] = card.choices(this.duel);
        if (Object.keys(firstChoice).length > 0) {
            this.setPendingCard(card);
        } else {
            this.buy(card, firstChoice);
        }
    }

    setPendingCard(card) {
        this.pendingCard = card;
        this.refresh();
    }

    buy(card, choice) {
        this.pendingCard = null;
        this.sounds.play('card');
        this.perform(() => this.duel.buyCard(card, choice), `buys ${card.name}`, !['Break', 'Theft'].includes(card.name));
    }

    endTurn() {
        this.duel.endTurn();
        this.beginTurn();
    }

    perform(action, description = '', canBlock = true) {
        const { name } = this.duel.activePlayer.monster;
        const before = this.readValues();
        const stateBefore = this.effects.readState(this.duel);
        action();
        const after = this.readValues();
        const changes = Object.keys(after).filter(key => after[key] !== before[key]).map(key => `${key} ${before[key]} → ${after[key]}`);
        const summary = [description, ...changes].filter(Boolean).join(', ');
        if (summary) {
            this.log = [...this.log, `${name}: ${summary}`].slice(-this.logLength);
        }
        this.refresh();
        this.effects.play(this.monsterViews, this.duel.activeIndex, stateBefore, this.effects.readState(this.duel), canBlock);
        if (this.duel.winner) {
            const winnerIndex = this.duel.players.indexOf(this.duel.winner);
            this.effects.playEnding(this.monsterViews[winnerIndex], this.monsterViews[1 - winnerIndex], this.isTwoPlayers || winnerIndex === this.humanIndex);
        }
    }

    readValues() {
        const { players, tracks } = this.duel;
        const monsterValues = players.flatMap(({ monster }) => [[`${monster.name} HP`, monster.hp], [`${monster.name} energy`, monster.energy]]);
        return Object.fromEntries([...monsterValues, ['red', tracks.red.position], ['blue', tracks.blue.position]]);
    }

    pause() {
        return new Promise(resolve => this.time.delayedCall(this.stepDelay, resolve));
    }

    async playComputerTurn() {
        const { duel, computer } = this;
        await this.pause();
        while (duel.retossesLeft > 0) {
            const keptDice = computer.chooseKeptDice(duel);
            this.diceToExchange = new Set(duel.pool.all.map((_, index) => index).filter(index => !keptDice.includes(index)));
            this.refresh();
            await this.pause();
            if (this.diceToExchange.size === 0) {
                break;
            }
            this.exchangeDice();
            await this.pause();
        }
        this.useDice();
        await this.pause();
        if (duel.phase === 'choosing track') {
            const colour = computer.chooseTrack(duel);
            this.perform(() => colour ? duel.chooseTrack(colour) : duel.skipTrackChoice());
            await this.pause();
        }
        while (duel.phase === 'placing traps') {
            this.digTrap(computer.chooseTrap(duel));
            await this.pause();
        }
        await this.shopForComputer();
        if (!duel.winner) {
            this.endTurn();
        }
    }

    async shopForComputer() {
        const { duel, computer } = this;
        while (duel.phase === 'resolved') {
            const purchase = computer.choosePurchase(duel);
            if (purchase) {
                this.buy(purchase.card, purchase.choice);
            } else if (computer.wantsSwap(duel)) {
                this.perform(() => duel.swapOffer(), 'swaps the cards');
            } else {
                return;
            }
            await this.pause();
        }
    }
}
