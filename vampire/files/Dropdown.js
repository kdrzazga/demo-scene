class Dropdown {
    constructor(scene, x, y, width, label, optionNames, selected, onSelect) {
        this.label = label;
        this.optionNames = optionNames;
        this.selected = selected;
        this.onSelect = onSelect;
        this.optionSpacing = 40;
        this.isOpen = false;
        this.button = new Button(scene, x, y, width, '', () => this.toggle());
        this.options = Object.keys(optionNames).map((key, index) =>
            new Button(scene, x, y + (index + 1) * this.optionSpacing, width, optionNames[key], () => this.choose(key)));
        this.refresh();
    }

    toggle() {
        this.isOpen = !this.isOpen;
        this.refresh();
    }

    choose(key) {
        this.selected = key;
        this.isOpen = false;
        this.refresh();
        this.onSelect(key);
    }

    refresh() {
        this.button.setLabel(`${this.label}: ${this.optionNames[this.selected]} ${this.isOpen ? '\u25B4' : '\u25BE'}`);
        this.options.forEach(option => option.setVisible(this.isOpen));
    }
}
