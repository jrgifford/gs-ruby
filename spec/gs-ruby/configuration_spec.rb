# frozen_string_literal: true
require 'spec_helper'

describe GS::Configuration do
  subject(:configuration) { described_class.new }

  describe '#bin_path' do
    let(:bin_path) { 'path-to-bin' }

    context 'when bin path has been set' do
      before { configuration.bin_path = bin_path }

      it 'returns the bin path that was set' do
        expect(configuration.bin_path).to eql(bin_path)
      end
    end

    context 'when no bin path has been set' do
      before { configuration.bin_path = nil }

      it 'returns the default bin path' do
        expect(configuration.bin_path).to eql('gs')
      end
    end
  end

  describe '#default_options' do
    let(:default_options) { { 'NO_PAUSE' => nil } }

    context 'when default options have been set' do
      before { configuration.default_options = default_options }

      it 'returns the options that were set' do
        expect(configuration.default_options).to eql(default_options)
      end
    end

    context 'when no default options have been set' do
      before { configuration.default_options = nil }

      it 'returns the safe default options' do
        expect(configuration.default_options).to eql(
          GS::BATCH => nil,
          GS::SAFER => nil
        )
      end
    end
  end

  describe '#logger' do
    let(:logger) { double }

    context 'when a logger has been set' do
      before { configuration.logger = logger }

      it 'returns the logger that was set' do
        expect(configuration.logger).to eql(logger)
      end
    end

    context 'when no logger has been set' do
      it 'returns a null logger' do
        expect(configuration.logger).to be_a(GS::NullLogger)
      end

      it 'configures the logger to use the bin path as the prog name' do
        expect(configuration.logger.progname).to eql(configuration.bin_path)
      end
    end
  end

  describe '#allow_unsafe_options?' do
    it 'defaults to false' do
      expect(configuration.allow_unsafe_options?).to be(false)
    end

    it 'returns true when unsafe options are explicitly allowed' do
      configuration.allow_unsafe_options = true

      expect(configuration.allow_unsafe_options?).to be(true)
    end
  end
end
