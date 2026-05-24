# frozen_string_literal: true
require 'gs-ruby/options'

module GS
  # Logger implementation used by default to avoid leaking command lines,
  # paths, or Ghostscript diagnostics into application logs.
  class NullLogger
    attr_accessor :progname

    def debug(*_args); end

    def info(*_args); end

    def warn(*_args); end

    def error(*_args); end

    def fatal(*_args); end

    def unknown(*_args); end
  end

  # A configuration object used to define the path to the Ghostscript command,
  # any default options and the logger that should be used.
  #
  # * This is usually not instantiated directly, but rather by way of
  #   calling +GS.configure+.
  class Configuration
    attr_writer :bin_path,
                :default_options,
                :logger

    attr_writer :allow_unsafe_options

    DEFAULT_OPTIONS = {
      GS::BATCH => nil,
      GS::SAFER => nil
    }.freeze

    # Gets the bin path to the Ghostscript command.
    #
    # * If no path has been set, it returns +'gs'+ as the default.
    #
    # @return [String] the path to the Ghostscript command
    def bin_path
      @bin_path ||= 'gs'
    end

    # Gets the default options.
    #
    # * If no default options have been set, it returns a set of options
    #   where +GS::BATCH+ and +GS::SAFER+ are set by default.
    #
    # @example Configuring a default option that requires a value
    #   GS.configure do |config|
    #     # Results in the switch -sProcessColorModel=DeviceCMYK
    #     config.default_options[GS::PROCESS_COLOR_MODEL] = 'DeviceCMYK'
    #   end
    #
    # @example Configuring a default option that does not require a value
    #   GS.configure do |config|
    #     # Results in the switch -dNOPAUSE
    #     config.default_options[GS::NO_PAUSE] = nil
    #   end
    #
    # @example Removing a default option that already exists
    #   GS.configure do |config|
    #     # GS::BATCH and GS::SAFER are configured by default.
    #     # GS::SAFER is restored when commands are built unless unsafe
    #     # options are explicitly allowed.
    #     config.default_options.delete(GS::BATCH)
    #   end
    #
    # @return [Hash] the default options and their values
    #
    # @see Command#option
    def default_options
      @default_options ||= DEFAULT_OPTIONS.dup
    end

    # Gets the logger object.
    #
    # * If no logger has been set, it instantiates and returns a null logger
    #   that discards all messages.
    #
    # @return [Object] the logger instance used for logging
    def logger
      @logger ||= NullLogger.new.tap do |logger|
        logger.progname = bin_path
      end
    end

    # Returns whether unsafe Ghostscript options, such as +GS::NO_SAFER+,
    # may be used.
    #
    # @return [Boolean]
    def allow_unsafe_options?
      @allow_unsafe_options == true
    end
  end
end
