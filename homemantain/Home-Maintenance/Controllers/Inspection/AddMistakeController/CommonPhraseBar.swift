//
//  CommonPhraseBar.swift
//  Home-Maintenance
//
//  缺失「說明」欄的常用詞彙快捷
//

import UIKit

private let maxRemarkLength = 50

struct CommonPhrases {
    static let didChange = Notification.Name("CommonPhrasesDidChange")
    private static let key = "COMMON_PHRASES"

    static var all: [String] {
        get { return UserDefaults.standard.stringArray(forKey: key) ?? [] }
        set {
            UserDefaults.standard.set(newValue, forKey: key)
            NotificationCenter.default.post(name: didChange, object: nil)
        }
    }
}

/// 一列可左右捲動的詞彙按鈕。說明欄下方與鍵盤上方各放一個。
class CommonPhraseBar: UIView {
    private weak var textView: UITextView?
    private weak var controller: UIViewController?
    private let scrollView = UIScrollView()
    private let phraseStack = UIStackView()
    private let themeColor = UIColor(red: 0.565, green: 0.129, blue: 0.149, alpha: 1)

    static func attach(to textView: UITextView, in controller: UIViewController) {
        let bar = CommonPhraseBar(textView: textView, controller: controller, showsDone: false)
        bar.translatesAutoresizingMaskIntoConstraints = false
        controller.view.addSubview(bar)
        NSLayoutConstraint.activate([
            bar.topAnchor.constraint(equalTo: textView.bottomAnchor, constant: 10),
            bar.leadingAnchor.constraint(equalTo: textView.leadingAnchor),
            bar.trailingAnchor.constraint(equalTo: textView.trailingAnchor),
            bar.heightAnchor.constraint(equalToConstant: 56)
        ])

        // 鍵盤彈出時下方那列會被蓋住，所以鍵盤上方再放一列
        let accessory = CommonPhraseBar(textView: textView, controller: controller, showsDone: true)
        accessory.frame = CGRect(x: 0, y: 0, width: controller.view.bounds.width, height: 56)
        accessory.autoresizingMask = .flexibleWidth
        accessory.backgroundColor = UIColor(white: 0.93, alpha: 1)
        textView.inputAccessoryView = accessory
    }

    private init(textView: UITextView, controller: UIViewController, showsDone: Bool) {
        self.textView = textView
        self.controller = controller
        super.init(frame: .zero)

        phraseStack.spacing = 10
        phraseStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.addSubview(phraseStack)

        let row = UIStackView(arrangedSubviews: [scrollView, makeButton(title: "管理詞彙", filled: true, action: #selector(managePressed))])
        if showsDone {
            row.addArrangedSubview(makeButton(title: "完成", filled: true, action: #selector(donePressed)))
        }
        row.spacing = 10
        row.translatesAutoresizingMaskIntoConstraints = false
        addSubview(row)

        let sideMargin: CGFloat = showsDone ? 10 : 0
        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: leadingAnchor, constant: sideMargin),
            row.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -sideMargin),
            row.centerYAnchor.constraint(equalTo: centerYAnchor),
            row.heightAnchor.constraint(equalToConstant: 44),
            phraseStack.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor),
            phraseStack.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor),
            phraseStack.topAnchor.constraint(equalTo: scrollView.topAnchor),
            phraseStack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
            phraseStack.heightAnchor.constraint(equalTo: scrollView.heightAnchor)
        ])

        NotificationCenter.default.addObserver(self, selector: #selector(reload), name: CommonPhrases.didChange, object: nil)
        reload()
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func makeButton(title: String, filled: Bool, action: Selector) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title, for: .normal)
        button.setTitleColor(filled ? .white : themeColor, for: .normal)
        button.backgroundColor = filled ? themeColor : .white
        button.titleLabel?.font = UIFont.systemFont(ofSize: 20)
        button.contentEdgeInsets = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 16)
        button.layer.borderWidth = 1
        button.layer.borderColor = themeColor.cgColor
        button.layer.cornerRadius = 6
        button.setContentCompressionResistancePriority(.required, for: .horizontal)
        button.setContentHuggingPriority(.required, for: .horizontal)
        button.addTarget(self, action: action, for: .touchUpInside)
        return button
    }

    @objc private func reload() {
        phraseStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let phrases = CommonPhrases.all
        if phrases.isEmpty {
            let hint = UILabel()
            hint.text = "尚無常用詞彙，請按「管理詞彙」新增"
            hint.textColor = .gray
            phraseStack.addArrangedSubview(hint)
        }
        for phrase in phrases {
            phraseStack.addArrangedSubview(makeButton(title: phrase, filled: false, action: #selector(phrasePressed(_:))))
        }
    }

    @objc private func phrasePressed(_ sender: UIButton) {
        guard let textView = textView, let phrase = sender.currentTitle else { return }
        // 注音等輸入法組字中的文字先定案，避免插入位置錯亂
        textView.unmarkText()
        let range = textView.selectedRange
        let result = (textView.text as NSString).replacingCharacters(in: range, with: phrase)
        // 程式插入不會經過 textView(_:shouldChangeTextIn:)，字數要在這裡擋
        guard result.count <= maxRemarkLength else {
            let alert = UIAlertController(title: "提醒", message: "說明最多 \(maxRemarkLength) 字", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "確定", style: .default, handler: nil))
            controller?.present(alert, animated: true, completion: nil)
            return
        }
        textView.text = result
        textView.selectedRange = NSRange(location: range.location + (phrase as NSString).length, length: 0)
    }

    @objc private func managePressed() {
        textView?.resignFirstResponder()
        let navigation = UINavigationController(rootViewController: CommonPhraseListController(style: .grouped))
        navigation.modalPresentationStyle = .formSheet
        controller?.present(navigation, animated: true, completion: nil)
    }

    @objc private func donePressed() {
        textView?.resignFirstResponder()
    }
}

/// 常用詞彙的新增、修改、刪除
class CommonPhraseListController: UITableViewController {
    private var phrases = CommonPhrases.all

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "常用詞彙"
        navigationItem.leftBarButtonItem = UIBarButtonItem(title: "完成", style: .done, target: self, action: #selector(donePressed))
        navigationItem.rightBarButtonItem = UIBarButtonItem(title: "新增", style: .plain, target: self, action: #selector(addPressed))
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return phrases.count
    }

    override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        return "按右上角「新增」加入詞彙；點一下詞彙可修改；向左滑可刪除。"
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "phrase") ?? UITableViewCell(style: .default, reuseIdentifier: "phrase")
        cell.textLabel?.text = phrases[indexPath.row]
        cell.textLabel?.numberOfLines = 0
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        showEditor(title: "修改詞彙", text: phrases[indexPath.row]) { phrase in
            self.phrases[indexPath.row] = phrase
        }
    }

    override func tableView(_ tableView: UITableView, titleForDeleteConfirmationButtonForRowAt indexPath: IndexPath) -> String? {
        return "刪除"
    }

    override func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCellEditingStyle, forRowAt indexPath: IndexPath) {
        guard editingStyle == .delete else { return }
        phrases.remove(at: indexPath.row)
        CommonPhrases.all = phrases
        tableView.deleteRows(at: [indexPath], with: .automatic)
    }

    private func showEditor(title: String, text: String, apply: @escaping (String) -> Void) {
        let alert = UIAlertController(title: title, message: "最多 \(maxRemarkLength) 字", preferredStyle: .alert)
        alert.addTextField { $0.text = text }
        alert.addAction(UIAlertAction(title: "取消", style: .cancel, handler: nil))
        alert.addAction(UIAlertAction(title: "儲存", style: .default) { _ in
            let input = (alert.textFields?.first?.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !input.isEmpty else { return }
            apply(String(input.prefix(maxRemarkLength)))
            CommonPhrases.all = self.phrases
            self.tableView.reloadData()
        })
        present(alert, animated: true, completion: nil)
    }

    @objc private func addPressed() {
        showEditor(title: "新增詞彙", text: "") { phrase in
            self.phrases.append(phrase)
        }
    }

    @objc private func donePressed() {
        dismiss(animated: true, completion: nil)
    }
}
