module.exports = function reward(id, correct, total) {
 const sizes = {literacy:2,numeracy:2,living:4};
 if (!Object.hasOwn(sizes,id) || sizes[id]!==total || !Number.isInteger(correct) || correct<0 || correct>total) throw new RangeError('Invalid result');
 return correct===total?10:0;
};
