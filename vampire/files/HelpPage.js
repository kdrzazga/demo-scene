class HelpPage {
    constructor(page) {
        this.page = page;
        this.classic = new Ruleset('classic');
        this.modern = new Ruleset('new');
        this.chipCatalog = new ChipCatalog(this.modern);
        this.classicChips = new ChipCatalog(this.classic);
        this.characterCatalog = new CharacterCatalog(this.modern);
        this.classicCharacters = new CharacterCatalog(this.classic);
        this.characterNotes = {
            'van-helsing': 'A priest. The only one with crucifix and holy water. No pike or axe.',
            'zdenek': 'A strong boy. The only one with pike and axe. Cannot shoot, so no silver bullet. Only 1 dodge.',
            'holmwood': 'A gentleman. 2 silver bullets. Pike and axe are not weapons for a gentleman.',
            'zagloba': 'Only on the Poland map, in place of Lord Holmwood. Twice his HP. No false trail can mislead him, but he may spend the 2nd and 3rd turn of a night at a feast.',
            'assassin': 'Only on the Black Sea map, in place of Lord Holmwood. Walks up to 2 roads at night. The vampire cannot target him in the first action of a fight. The only one with the sneak attack.',
            'vampire': 'Moves in secret. Feeds on cities, plots against the hunters and raises zombies.'
        };
        this.targetNames = { 0: 'No target', 1: '1 target', 2: '2 targets', 3: 'Every hunter' };
    }

    build() {
        this.fill('characters', this.characterTable());
        this.fill('hunter-chips', this.hunterChips().map(chip => this.chipCard(chip, this.describeOwners(chip))).join(''));
        this.fill('vampire-chips', this.chipCatalog.vampireChips.map(chip => this.chipCard(chip, this.describeVampireChip(chip))).join(''));
        this.fill('zombie-chip', this.chipCard(this.chipCatalog.zombie, 'Gained after every 5th turn, at most 3. 2 HP each.'));
        for (const ruleset of [this.classic, this.modern]) {
            const matrix = new FightMatrix(ruleset);
            this.fill(`night-matrix-${ruleset.kind}`, this.matrixTable(matrix, true));
            this.fill(`day-matrix-${ruleset.kind}`, this.matrixTable(matrix, false));
        }
    }

    fill(id, html) {
        this.page.getElementById(id).innerHTML = html;
    }

    tag(ruleset) {
        return `<span class="tag ${ruleset.kind}">${ruleset.name}</span>`;
    }

    hunterChips() {
        return [...this.chipCatalog.hunterChips, ...this.chipCatalog.weaponChips];
    }

    chipImage(key, className) {
        return `<img class="${className}" src="resources/chips/${key}.png" alt="">`;
    }

    chipCard(chip, details) {
        return `<div class="chip">${this.chipImage(chip.key, 'chip-image')}<div><h3>${chip.name}</h3>${this.describeChip(chip)}<p class="details">${details}</p></div></div>`;
    }

    describeChip(chip) {
        const classicChip = this.classicChips.find(chip.key);
        if (!classicChip) {
            return `<p>${this.tag(this.modern)} ${chip.description}</p>`;
        }
        if (classicChip.description === chip.description) {
            return `<p>${chip.description}</p>`;
        }
        return `<p>${this.tag(this.classic)} ${classicChip.description}</p><p>${this.tag(this.modern)} ${chip.description}</p>`;
    }

    copiesFor(character, chip) {
        return character.chipCopies[chip.key] ?? chip.copies;
    }

    describeOwners(chip) {
        const owners = this.characterCatalog.allHunters.filter(hunter => this.copiesFor(hunter, chip) > 0)
            .map(hunter => `${hunter.name} ${this.copiesFor(hunter, chip)}`);
        return `Copies: ${owners.join(', ')}`;
    }

    describeVampireChip(chip) {
        return `${this.targetNames[chip.targets]}. Copies: ${chip.copies}`;
    }

    characterTable() {
        const rows = this.characterCatalog.everyone().map((character, index) => {
            const isVampire = character === this.characterCatalog.vampire;
            const chips = isVampire ? this.classicChips.vampireChips : this.hunterChips();
            const chipCount = chips.reduce((sum, chip) => sum + this.copiesFor(character, chip), 0);
            const scareNote = isVampire ? ` (${this.tag(this.modern)} +2 scare)` : '';
            const classicHp = this.classicCharacters.everyone()[index].maxHp;
            return `<tr><td><img class="portrait" src="resources/portraits/small/${character.key}.png" alt=""></td><th>${character.name}</th>`
                + `<td>${classicHp}</td><td>${character.maxHp}</td><td>${chipCount}${scareNote}</td><td>${this.characterNotes[character.key]}</td></tr>`;
        });
        const header = `<tr><th></th><th>Character</th><th>HP ${this.tag(this.classic)}</th><th>HP ${this.tag(this.modern)}</th><th>Chips</th><th></th></tr>`;
        return `<table>${header}${rows.join('')}</table>`;
    }

    matrixTable(matrix, isNight) {
        const columns = isNight ? matrix.nightColumns : matrix.dayColumns;
        const header = columns.map(key => `<th>${this.chipImage(key, 'mini')}<br>${this.chipCatalog.find(key).name}</th>`).join('');
        const rows = this.hunterChips().map(chip => {
            const cells = columns.map(column => this.matrixCell(matrix.lookup(isNight, chip.key, column)));
            return `<tr><th class="row-name">${this.chipImage(chip.key, 'mini')} ${chip.name}</th>${cells.join('')}</tr>`;
        });
        return `<table class="matrix"><tr><th>Hunter / Vampire</th>${header}</tr>${rows.join('')}</table>`;
    }

    matrixCell(cell) {
        const blocked = cell.escapeBlocked ? '<span class="blocked">blocked</span>' : '';
        return `<td><span class="vampire-loss">${cell.vampireLoss}</span>/<span class="hunter-loss">${cell.hunterLoss}</span>${blocked}</td>`;
    }
}

new HelpPage(document).build();
