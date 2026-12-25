class Vial {
    constructor(isCorked = false) {
        this.portions = 2;
        this.isCorked = isCorked;
    }

    canAbsorb() {
        return !this.isCorked && this.portions > 0;
    }

    absorb() {
        this.portions--;
    }

    toggleCork() {
        this.isCorked = !this.isCorked;
    }
}
