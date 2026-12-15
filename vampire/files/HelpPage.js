class HelpPage {
    constructor(page) {
        this.page = page;
        this.chipCatalog = new ChipCatalog();
        this.characterCatalog = new CharacterCatalog();
        this.matrix = new FightMatrix();
        this.characterNotes = {
            'van-helsing': 'A priest. The only one with crucifix and holy water. No pike or axe.',
            'zdenek': 'A strong boy. The only one with pike and axe. Cannot shoot, so no silver bullet. Only 1 dodge.',
            'holmwood': 'A gentleman. 2 silver bullets. Pike and axe are not weapons for a gentleman.',
            'vampire': 'Moves in secret. Feeds on cities, plots against the hunters and raises zombies.'
        };
        this.targetNames = { 0: 'No target', 1: '1 target', 2: '2 targets', 3: 'Every hunter' };
    }

    build() {
        this.fill('characters', this.characterTable());
        this.fill('hunter-chips', this.hunterChips().map(chip => this.chipCard(chip, this.describeOwners(chip))).join(''));
        this.fill('vampire-chips', this.chipCatalog.vampireChips.map(chip => this.chipCard(chip, this.describeVampireChip(chip))).join(''));
        this.fill('zombie-chip', this.chipCard(this.chipCatalog.zombie, 'Gained after every 5th turn, at most 3. 2 HP each.'));
        this.fill('night-matrix', this.matrixTable(true));
        this.fill('day-matrix', this.matrixTable(false));
    }

    fill(id, html) {
        this.page.getElementById(id).innerHTML = html;
    }

    hunterChips() {
        return [...this.chipCatalog.hunterChips, ...this.chipCatalog.weaponChips];
    }

    chipImage(key, className) {
        return `<img class="${className}" src="resources/chips/${key}.png" alt="">`;
    }

    chipCard(chip, details) {
        return `<div class="chip">${this.chipImage(chip.key, 'chip-image')}<div><h3>${chip.name}</h3><p>${chip.description}</p><p class="details">${details}</p></div></div>`;
    }

    copiesFor(character, chip) {
        return character.chipCopies[chip.key] ?? chip.copies;
    }

    describeOwners(chip) {
        const owners = this.characterCatalog.hunters.filter(hunter => this.copiesFor(hunter, chip) > 0)
            .map(hunter => `${hunter.name} ${this.copiesFor(hunter, chip)}`);
        return `Copies: ${owners.join(', ')}`;
    }

    describeVampireChip(chip) {
        return `${this.targetNames[chip.targets]}. Copies: ${chip.copies}`;
    }

    characterTable() {
        const rows = this.characterCatalog.all().map(character => {
            const chips = character === this.characterCatalog.vampire ? this.chipCatalog.vampireChips : this.hunterChips();
            const chipCount = chips.reduce((sum, chip) => sum + this.copiesFor(character, chip), 0);
            return `<tr><td><img class="portrait" src="resources/portraits/small/${character.key}.png" alt=""></td><th>${character.name}</th>`
                + `<td>${character.maxHp}</td><td>${chipCount}</td><td>${this.characterNotes[character.key]}</td></tr>`;
        });
        return `<table><tr><th></th><th>Character</th><th>HP</th><th>Chips</th><th></th></tr>${rows.join('')}</table>`;
    }

    matrixTable(isNight) {
        const columns = isNight ? this.matrix.nightColumns : this.matrix.dayColumns;
        const header = columns.map(key => `<th>${this.chipImage(key, 'mini')}<br>${this.chipCatalog.find(key).name}</th>`).join('');
        const rows = this.hunterChips().map(chip => {
            const cells = columns.map(column => this.matrixCell(this.matrix.lookup(isNight, chip.key, column)));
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
