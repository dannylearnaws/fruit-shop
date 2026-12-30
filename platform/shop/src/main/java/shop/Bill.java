package shop;

class Bill {

    static final String LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";

    // every order gets a number for the bill, for example A-17
    // a new letter after every thousand orders, and after Z comes A again
    static String number(long order) {
        long thousands = order / 1000;
        char letter = LETTERS.charAt((int) (thousands % LETTERS.length()));
        return letter + "-" + order;
    }
}
