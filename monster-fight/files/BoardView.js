class BoardView {
    constructor(scene) {
        this.scene = scene;
        this.layer = scene.add.container(0, 0);
        this.gold = 0xe8b64c;
        this.trackColours = { red: 0xc0392b, blue: 0x2f6fc4 };
        this.icons = { attack: '⚔️', heal: '❤️', red: '🔴', blue: '🔵', energy: '⚡', special: 'S' };
        this.diceLabels = [];
        this.indicators = {};
        this.fieldSize = 44;
        this.descriptions = {
            'Trap': 'Set it on a field: opponent loses 1 HP there',
            'Blow': 'Opponent loses 2 HP',
            'Blue pull': 'Blue indicator moves 1 field to you',
            'Red pull': 'Red indicator moves 1 field to you',
            'Break': 'Opponent drops a permanent card',
            'Extra turn': 'Play again after this turn',
            'Theft': 'Take a permanent card from the opponent',
            'Shield': 'Permanent: ignores the first hit, then is lost',
            'Extra die': 'Permanent: 1 more white die every turn',
            'Claws': 'Permanent: +1 attack every turn'
        };
    }

    clear() {
        this.scene.tweens.killTweensOf(this.layer.list);
        this.layer.removeAll(true);
        this.diceLabels = [];
        this.indicators = {};
    }

    text(x, y, content, size, colour = '#f0e6d2', width = 0) {
        const label = this.scene.add.text(x, y, content, {
            fontFamily: 'Verdana, "Segoe UI Emoji"', fontSize: `${size}px`, color: colour, align: 'center',
            padding: { top: 4, bottom: 4 }, ...(width ? { wordWrap: { width } } : {})
        }).setOrigin(0.5);
        this.layer.add(label);
        return label;
    }

    box(x, y, width, height, fill, stroke, onClick = null) {
        const box = this.scene.add.rectangle(x, y, width, height, fill).setStrokeStyle(3, stroke);
        if (onClick) {
            box.setInteractive({ useHandCursor: true }).on('pointerdown', onClick);
        }
        this.layer.add(box);
        return box;
    }

    drawMonster(x, { monster }, title, isActive) {
        this.box(x, 255, 250, 480, 0x2a2018, isActive ? this.gold : 0x5a4a38);
        this.text(x, 40, title, 15, '#b8a888');
        this.text(x, 315, monster.name, 20, '#e8b64c');
        this.text(x, 355, `❤️ ${monster.hp} / ${monster.maxHp}`, 22);
        this.text(x, 392, `⚡ ${monster.energy}`, 22);
        this.text(x, 448, monster.permanentCards.map(card => card.name).join(', ') || 'no permanent cards', 14, '#b8a888', 230);
    }

    fieldX(field) {
        return 332 + (field - 1) * this.fieldSize;
    }

    slideIndicator(colour, fromField) {
        const indicator = this.indicators[colour];
        const target = indicator.x;
        this.layer.bringToTop(indicator.setX(this.fieldX(fromField)));
        this.scene.tweens.add({ targets: indicator, x: target, duration: 700, ease: 'Sine.easeInOut' });
    }

    drawTrack(y, track, players, choices, onChoice) {
        const { fieldSize } = this;
        for (let field = 1; field <= track.fieldCount; field++) {
            const x = this.fieldX(field);
            const isEdge = field === 1 || field === track.fieldCount;
            const isChoice = choices.some(choice => choice.colour === track.colour && choice.field === field);
            this.box(x, y, fieldSize - 4, fieldSize, isEdge ? 0x6b5320 : 0x3a2e22, isChoice ? this.gold : 0x5a4a38,
                isChoice ? () => onChoice({ colour: track.colour, field }) : null);
            const trap = track.traps.find(candidate => candidate.field === field);
            if (trap) {
                this.text(x, y, trap.owner === players[0] ? '◀🪤' : '🪤▶', 14);
            }
            if (track.position === field) {
                const indicator = this.scene.add.circle(x, y, 15, this.trackColours[track.colour]).setStrokeStyle(3, 0xffffff);
                this.layer.add(indicator);
                this.indicators[track.colour] = indicator;
            }
        }
    }

    drawCard(x, card, price, isAvailable, onClick) {
        this.box(x, 425, 200, 120, card.isPermanent ? 0x24402c : 0x3a2e4a, isAvailable ? this.gold : 0x5a4a38, isAvailable ? onClick : null)
            .setAlpha(isAvailable ? 1 : 0.6);
        this.text(x, 385, `${card.name}   ⚡${price}`, 17, '#e8b64c');
        this.text(x, 438, this.descriptions[card.name], 14, '#f0e6d2', 180);
    }

    drawDie(x, die, isSelected, hint, onClick) {
        const y = isSelected ? 572 : 585;
        const box = this.box(x, y, 66, 66, die.colour === 'red' ? 0xb3261e : 0xffffff, isSelected ? this.gold : 0x1a120c, onClick);
        this.addTooltip(box, x, hint);
        this.layer.add(this.scene.add.rectangle(x, y, 48, 48, 0xf6ecd4));
        this.diceLabels.push(this.text(x, y, this.icons[die.face], 28, '#3b1d5e'));
        if (isSelected) {
            this.text(x, 622, 'exchange', 13, '#e8b64c');
        }
    }

    tumbleDice(indexes) {
        const icons = Object.values(this.icons);
        for (const index of indexes) {
            const label = this.diceLabels[index];
            const finalIcon = label.text;
            const spinCount = 6 + index;
            for (let spin = 1; spin <= spinCount; spin++) {
                this.scene.time.delayedCall(spin * 55, () => {
                    if (label.active) {
                        const isLast = spin === spinCount;
                        label.setText(isLast ? finalIcon : Phaser.Utils.Array.GetRandom(icons)).setAngle(isLast ? 0 : spin * 50);
                    }
                });
            }
        }
    }

    addTooltip(target, x, { title, effect }) {
        let parts = [];
        if (!target.input) {
            target.setInteractive();
        }
        target.on('pointerover', () => {
            const heading = this.text(x, 0, title, 17, '#e8b64c');
            const body = this.text(x, 0, effect, 15, '#f0e6d2', 340);
            const width = Math.max(heading.width, body.width) + 28;
            const height = heading.height + body.height + 16;
            const top = 530 - height;
            const background = this.box(x, top + height / 2, width, height, 0x14100c, this.gold);
            this.layer.bringToTop(heading).bringToTop(body);
            heading.setY(top + 8 + heading.height / 2);
            body.setY(top + 8 + heading.height + body.height / 2);
            parts = [background, heading, body];
        });
        target.on('pointerout', () => {
            parts.forEach(part => part.destroy());
            parts = [];
        });
    }

    drawButton(x, label, onClick, { y = 675, width = 200, isSelected = true } = {}) {
        const box = this.box(x, y, width, 46, isSelected ? 0x7a4a1c : 0x2a2018, isSelected ? this.gold : 0x5a4a38, onClick);
        this.text(x, y, label, 16);
        return box;
    }
}
