//
//  LCAppTileView.swift
//  LiveContainerSwiftUI
//
//  The app shown as an icon with its name under it, for the icon grid layout of My Apps.
//

import Foundation
import UIKit

final class LCAppTileRootView: UIView {
    static let tileHeight: CGFloat = 96
    static let iconSize: CGFloat = 60

    private let iconImageView = UIImageView()
    private let nameLabel = UILabel()
    private let activityIndicator = UIActivityIndicatorView(style: .medium)

    override var intrinsicContentSize: CGSize {
        CGSize(width: UIView.noIntrinsicMetric, height: Self.tileHeight)
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupView()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupView()
    }

    private func setupView() {
        isOpaque = false
        backgroundColor = .clear

        iconImageView.translatesAutoresizingMaskIntoConstraints = false
        iconImageView.contentMode = .scaleAspectFit
        iconImageView.layer.cornerRadius = 14
        iconImageView.layer.cornerCurve = .continuous
        iconImageView.clipsToBounds = true

        nameLabel.translatesAutoresizingMaskIntoConstraints = false
        nameLabel.font = .systemFont(ofSize: 12)
        nameLabel.textColor = .label
        nameLabel.textAlignment = .center
        nameLabel.numberOfLines = 2
        nameLabel.lineBreakMode = .byTruncatingTail

        activityIndicator.translatesAutoresizingMaskIntoConstraints = false
        activityIndicator.hidesWhenStopped = true

        addSubview(iconImageView)
        addSubview(nameLabel)
        addSubview(activityIndicator)

        NSLayoutConstraint.activate([
            iconImageView.topAnchor.constraint(equalTo: topAnchor, constant: 2),
            iconImageView.centerXAnchor.constraint(equalTo: centerXAnchor),
            iconImageView.widthAnchor.constraint(equalToConstant: Self.iconSize),
            iconImageView.heightAnchor.constraint(equalToConstant: Self.iconSize),

            nameLabel.topAnchor.constraint(equalTo: iconImageView.bottomAnchor, constant: 4),
            nameLabel.leadingAnchor.constraint(equalTo: leadingAnchor),
            nameLabel.trailingAnchor.constraint(equalTo: trailingAnchor),
            nameLabel.bottomAnchor.constraint(lessThanOrEqualTo: bottomAnchor),

            activityIndicator.centerXAnchor.constraint(equalTo: iconImageView.centerXAnchor),
            activityIndicator.centerYAnchor.constraint(equalTo: iconImageView.centerYAnchor)
        ])

        isAccessibilityElement = true
    }

    func update(model: LCAppModel, appInfo: LCAppInfo, darkModeIcon: Bool) {
        iconImageView.image = appInfo.iconIsDarkIcon(darkModeIcon) ?? UIImage()
        nameLabel.text = model.displayName

        // dimmed while it is being signed or is already running, like the banner's disabled Run button
        let isBusy = model.isSigningInProgress || model.isAppRunning
        iconImageView.alpha = isBusy ? 0.4 : 1
        if model.isSigningInProgress {
            activityIndicator.startAnimating()
        } else {
            activityIndicator.stopAnimating()
        }

        accessibilityLabel = model.displayName
        accessibilityTraits = isBusy ? [.button, .notEnabled] : .button
    }
}
