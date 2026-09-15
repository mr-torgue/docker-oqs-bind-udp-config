import argparse

def main():
    parser = argparse.ArgumentParser(description='Perform operations on numbers.')
    parser.add_argument('numbers', metavar='N', type=float, nargs='+', help='numbers to operate on')
    parser.add_argument('--operator', choices=['add', 'subtract', 'multiply'], default='add', help='operation to perform (default: add)')

    args = parser.parse_args()

    if args.operator == 'add':
        result = sum(args.numbers)
    elif args.operator == 'subtract':
        result = args.numbers[0] - sum(args.numbers[1:])
    elif args.operator == 'multiply':
        result = 1
        for num in args.numbers:
            result *= num

    print(result)

if __name__ == '__main__':
    main()